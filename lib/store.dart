import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'tnut_api.dart';

/// Tài khoản ứng dụng được lưu cục bộ trên thiết bị.
class LocalAccount {
  final String username;
  final String displayName;
  final String salt;
  final String passwordHash;

  const LocalAccount({
    required this.username,
    required this.displayName,
    required this.salt,
    required this.passwordHash,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'displayName': displayName,
        'salt': salt,
        'passwordHash': passwordHash,
      };

  factory LocalAccount.fromJson(Map<String, dynamic> json) => LocalAccount(
        username: asString(json['username']),
        displayName: asString(json['displayName']),
        salt: asString(json['salt']),
        passwordHash: asString(json['passwordHash']),
      );
}

/// Quản lý tài khoản ứng dụng và phiên TNUT đã liên kết.
///
/// - Tài khoản ứng dụng chỉ nằm trên thiết bị, mật khẩu được băm có muối.
/// - Phiên TNUT (access_token/refresh_token) lưu theo từng tài khoản ứng dụng;
///   mật khẩu TNUT không bao giờ được lưu lại.
class AppStore extends ChangeNotifier {
  static const String accountsKey = 'tnut_app_accounts_v1';
  static const String sessionKey = 'tnut_app_session_v1';
  static const String tnutPrefix = 'tnut_portal_session_v1_';
  static const int _hashRounds = 3000;

  final SharedPreferences _prefs;
  List<LocalAccount> _accounts = [];
  String? _currentUsername;
  TnutSession? _tnutSession;

  AppStore(this._prefs) {
    _load();
  }

  void _load() {
    try {
      final raw = _prefs.getString(accountsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _accounts = decoded
              .whereType<Map>()
              .map((e) => LocalAccount.fromJson(Map<String, dynamic>.from(e)))
              .where((a) => a.username.isNotEmpty)
              .toList();
        }
      }
    } catch (_) {
      _accounts = [];
    }
    final session = _prefs.getString(sessionKey);
    if (session != null && _accounts.any((a) => a.username == session)) {
      _currentUsername = session;
      _loadTnutFor(session);
    }
  }

  void _loadTnutFor(String username) {
    _tnutSession = null;
    try {
      final raw = _prefs.getString('$tnutPrefix$username');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final s = TnutSession.fromJson(Map<String, dynamic>.from(decoded));
          if (s.accessToken.isNotEmpty) _tnutSession = s;
        }
      }
    } catch (_) {
      _tnutSession = null;
    }
  }

  List<LocalAccount> get accounts => List.unmodifiable(_accounts);

  LocalAccount? get currentAccount {
    final name = _currentUsername;
    if (name == null) return null;
    for (final a in _accounts) {
      if (a.username == name) return a;
    }
    return null;
  }

  bool get isLoggedIn => currentAccount != null;

  TnutSession? get tnutSession => _tnutSession;

  bool get isTnutLinked => _tnutSession != null;

  static String _hashPassword(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$password'));
    final saltBytes = utf8.encode(salt);
    for (var i = 1; i < _hashRounds; i++) {
      digest = sha256.convert([...digest.bytes, ...saltBytes]);
    }
    return digest.toString();
  }

  static String _newSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String normalizeUsername(String input) => input.trim().toLowerCase();

  /// Trả về thông báo lỗi, hoặc null nếu đăng ký thành công.
  Future<String?> register({
    required String username,
    String displayName = '',
    required String password,
  }) async {
    final name = normalizeUsername(username);
    if (!RegExp(r'^[a-z0-9._-]{3,32}$').hasMatch(name)) {
      return 'Tên đăng nhập cần 3-32 ký tự, chỉ gồm chữ thường không dấu, số và . _ -';
    }
    if (password.length < 6) {
      return 'Mật khẩu cần ít nhất 6 ký tự.';
    }
    if (_accounts.any((a) => a.username == name)) {
      return 'Tên đăng nhập này đã được sử dụng trên thiết bị.';
    }
    final salt = _newSalt();
    final account = LocalAccount(
      username: name,
      displayName: displayName.trim().isEmpty ? name : displayName.trim(),
      salt: salt,
      passwordHash: _hashPassword(password, salt),
    );
    _accounts = [..._accounts, account];
    final ok = await _prefs.setString(
      accountsKey,
      jsonEncode(_accounts.map((a) => a.toJson()).toList()),
    );
    if (!ok) return 'Không thể lưu tài khoản trên thiết bị. Vui lòng thử lại.';
    _currentUsername = name;
    _tnutSession = null;
    await _prefs.setString(sessionKey, name);
    notifyListeners();
    return null;
  }

  /// Trả về thông báo lỗi, hoặc null nếu đăng nhập thành công.
  Future<String?> login({
    required String username,
    required String password,
  }) async {
    final name = normalizeUsername(username);
    LocalAccount? found;
    for (final a in _accounts) {
      if (a.username == name) {
        found = a;
        break;
      }
    }
    if (found == null) {
      return 'Tên đăng nhập hoặc mật khẩu không đúng.';
    }
    final hash = _hashPassword(password, found.salt);
    if (!_constantTimeEquals(hash, found.passwordHash)) {
      return 'Tên đăng nhập hoặc mật khẩu không đúng.';
    }
    _currentUsername = found.username;
    _loadTnutFor(found.username);
    await _prefs.setString(sessionKey, found.username);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _currentUsername = null;
    _tnutSession = null;
    await _prefs.remove(sessionKey);
    notifyListeners();
  }

  /// Lưu phiên TNUT sau khi đăng nhập thành công (hoặc sau khi refresh token).
  Future<void> linkTnut(TnutSession session) async {
    final account = currentAccount;
    if (account == null) return;
    _tnutSession = session;
    try {
      await _prefs.setString(
        '$tnutPrefix${account.username}',
        jsonEncode(session.toJson()),
      );
    } catch (_) {
      // Vẫn giữ phiên trong bộ nhớ nếu không ghi được.
    }
    notifyListeners();
  }

  Future<void> unlinkTnut() async {
    final account = currentAccount;
    _tnutSession = null;
    if (account != null) {
      await _prefs.remove('$tnutPrefix${account.username}');
    }
    notifyListeners();
  }
}
