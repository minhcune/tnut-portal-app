import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Lỗi chung khi gọi API TNUT (mạng, dữ liệu, nghiệp vụ...).
class TnutException implements Exception {
  final String message;
  final int? code;

  const TnutException(this.message, {this.code});

  @override
  String toString() => message;
}

/// Phiên đăng nhập TNUT hết hạn / không hợp lệ, cần liên kết lại.
class TnutAuthException extends TnutException {
  const TnutAuthException([
    String message =
        'Phiên đăng nhập TNUT đã hết hạn. Vui lòng liên kết lại tài khoản TNUT.',
  ]) : super(message, code: 401);
}

/// Thông tin phiên TNUT được lưu trên thiết bị (không lưu mật khẩu TNUT).
class TnutSession {
  final String accessToken;
  final String refreshToken;
  final String userName;
  final String fullName;
  final String displayName;

  const TnutSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userName,
    required this.fullName,
    this.displayName = '',
  });

  TnutSession copyWith({String? accessToken, String? refreshToken}) {
    return TnutSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      userName: userName,
      fullName: fullName,
      displayName: displayName,
    );
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'userName': userName,
        'fullName': fullName,
        'displayName': displayName,
      };

  factory TnutSession.fromJson(Map<String, dynamic> json) => TnutSession(
        accessToken: asString(json['access_token']),
        refreshToken: asString(json['refresh_token']),
        userName: asString(json['userName']),
        fullName: asString(json['fullName']),
        displayName: asString(json['displayName']),
      );
}

/// Client gọi API cổng TNUT (https://portal.tnut.edu.vn/api/).
class TnutApi {
  static const String origin = 'https://portal.tnut.edu.vn';
  static const String baseUrl = '$origin/api/';
  static const String _userAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';

  final http.Client _client;
  TnutSession? _session;
  final Future<void> Function(TnutSession session)? onSessionUpdated;

  TnutApi({http.Client? client, TnutSession? session, this.onSessionUpdated})
      : _client = client ?? http.Client(),
        _session = session;

  void close() => _client.close();

  Map<String, String> _headers({String? token, String? contentType}) {
    return {
      'User-Agent': _userAgent,
      'Accept': 'application/json, text/plain, */*',
      'Origin': origin,
      'Referer': '$origin/',
      if (contentType != null) 'Content-Type': contentType,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const TnutException(
        'Kết nối tới TNUT quá lâu. Vui lòng kiểm tra mạng và thử lại.',
      );
    } on SocketException {
      throw const TnutException(
        'Không kết nối được tới máy chủ TNUT. Vui lòng kiểm tra mạng và thử lại.',
      );
    } on HandshakeException {
      throw const TnutException(
        'Không thể thiết lập kết nối an toàn tới TNUT. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const TnutException(
        'Không kết nối được tới máy chủ TNUT. Vui lòng thử lại.',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      decoded = null;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    if (res.statusCode >= 500) {
      throw TnutException(
        'Máy chủ TNUT đang gặp sự cố (HTTP ${res.statusCode}). Vui lòng thử lại sau.',
        code: res.statusCode,
      );
    }
    throw TnutException(
      'Máy chủ TNUT trả về dữ liệu không hợp lệ (HTTP ${res.statusCode}).',
      code: res.statusCode,
    );
  }

  String? _messageOf(Map<String, dynamic> json) {
    for (final k in const ['message', 'error_description', 'error', 'Message']) {
      final v = asString(json[k]);
      if (v.isNotEmpty) return v;
    }
    return null;
  }

  Map<String, dynamic> _unwrapLogin(Map<String, dynamic> json) {
    if (json['access_token'] != null) return json;
    final data = json['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return json;
  }

  Future<Map<String, dynamic>> _postForm(
    String path,
    Map<String, String> form,
  ) async {
    final res = await _request(
      () => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers(contentType: 'application/x-www-form-urlencoded'),
        body: form,
      ),
    );
    return _decode(res);
  }

  Future<http.Response> _postJsonRaw(
    String path,
    Object body, {
    required String token,
  }) {
    final encoded = body is String ? body : jsonEncode(body);
    return _request(
      () => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token, contentType: 'application/json'),
        body: encoded,
      ),
    );
  }

  /// Đăng nhập cổng TNUT bằng MSSV/tên đăng nhập và mật khẩu.
  Future<TnutSession> login({
    required String username,
    required String password,
  }) async {
    final json = await _postForm('auth/login', {
      'grant_type': 'password',
      'username': username,
      'password': password,
      'uri': '$origin/#/',
      'vaitro': '',
      'mgr': '0',
    });
    final map = _unwrapLogin(json);
    final access = asString(map['access_token']);
    if (access.isEmpty) {
      throw TnutException(
        _messageOf(json) ??
            'Đăng nhập TNUT không thành công. Vui lòng kiểm tra tài khoản và mật khẩu.',
        code: asInt(json['code']),
      );
    }
    final fullName = asString(map['FullName']).isNotEmpty
        ? asString(map['FullName'])
        : asString(map['name']);
    final session = TnutSession(
      accessToken: access,
      refreshToken: asString(map['refresh_token']),
      userName: asString(map['userName']).isNotEmpty
          ? asString(map['userName'])
          : username,
      fullName: fullName,
      displayName: asString(map['name']),
    );
    _session = session;
    await onSessionUpdated?.call(session);
    return session;
  }

  Future<TnutSession> _refresh() async {
    final current = _session;
    if (current == null || current.refreshToken.isEmpty) {
      throw const TnutAuthException();
    }
    Map<String, dynamic> json;
    try {
      json = await _postForm('auth/login', {
        'grant_type': 'refresh_token',
        'refresh_token': current.refreshToken,
        'uri': '$origin/#/',
      });
    } on TnutAuthException {
      rethrow;
    } catch (_) {
      throw const TnutAuthException();
    }
    final map = _unwrapLogin(json);
    final access = asString(map['access_token']);
    if (access.isEmpty) {
      throw const TnutAuthException();
    }
    final newRefresh = asString(map['refresh_token']);
    final updated = current.copyWith(
      accessToken: access,
      refreshToken: newRefresh.isNotEmpty ? newRefresh : current.refreshToken,
    );
    _session = updated;
    await onSessionUpdated?.call(updated);
    return updated;
  }

  bool _isAuthFailure(http.Response res, Map<String, dynamic> json) {
    final code = asInt(json['code']);
    return res.statusCode == 401 || code == 401;
  }

  /// Gửi POST JSON có xác thực, tự làm mới token và thử lại một lần nếu cần.
  Future<Map<String, dynamic>> _authPost(String path, Object body) async {
    var session = _session;
    if (session == null || session.accessToken.isEmpty) {
      throw const TnutAuthException('Bạn chưa liên kết tài khoản TNUT.');
    }
    var res = await _postJsonRaw(path, body, token: session.accessToken);
    var json = _decode(res);
    if (_isAuthFailure(res, json)) {
      final refreshed = await _refresh();
      res = await _postJsonRaw(path, body, token: refreshed.accessToken);
      json = _decode(res);
      if (_isAuthFailure(res, json)) {
        throw const TnutAuthException();
      }
    }
    final code = asInt(json['code']);
    final ok = code == null || code == 200 || code == 201;
    if (!ok) {
      throw TnutException(
        _messageOf(json) ?? 'TNUT trả về lỗi (mã $code). Vui lòng thử lại.',
        code: code,
      );
    }
    return json;
  }

  List<Semester> _parseSemesters(dynamic data) {
    dynamic rawList = data;
    if (data is Map && data['ds_hoc_ky'] is List) {
      rawList = data['ds_hoc_ky'];
    }
    final out = <Semester>[];
    if (rawList is List) {
      for (final it in rawList) {
        if (it is Map) {
          out.add(Semester.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    return out;
  }

  static const Map<String, dynamic> _semesterListBody = {
    'filter': {'is_tieng_anh': null},
    'additional': {
      'paging': {'limit': 100, 'page': 1},
      'ordering': [
        {'name': 'hoc_ky', 'order_type': 1},
      ],
    },
  };

  /// Danh sách học kỳ có thời khóa biểu.
  Future<List<Semester>> fetchScheduleSemesters() async {
    final json =
        await _authPost('sch/w-locdshockytkbuser', _semesterListBody);
    return _parseSemesters(json['data']);
  }

  /// Thời khóa biểu theo tuần của một học kỳ.
  Future<ScheduleData> fetchSchedule(Object hocKy) async {
    final json = await _authPost('sch/w-locdstkbtuanusertheohocky', {
      'filter': {
        'hoc_ky': hocKy,
        'ten_hoc_ky': '',
        'is_xem_tkb_chung': false,
      },
      'additional': {
        'paging': {'limit': 100, 'page': 1},
        'ordering': [
          {'name': null, 'order_type': null},
        ],
      },
    });
    final data = json['data'];
    if (data is Map) {
      return ScheduleData.fromJson(Map<String, dynamic>.from(data));
    }
    return const ScheduleData(
      tietTrongNgay: [],
      weeks: [],
      thongBao: '',
      isShowTiet: true,
      isShowGioKetThuc: true,
    );
  }

  /// Danh sách học kỳ có điểm rèn luyện (học kỳ hiện tại thường đứng đầu).
  Future<List<Semester>> fetchConductSemesters() async {
    final json =
        await _authPost('report/w-locdanhsachhockydgrl', _semesterListBody);
    final list = _parseSemesters(json['data']);
    list.sort((a, b) =>
        (b.hienDienSv ?? -1).compareTo(a.hienDienSv ?? -1));
    return list;
  }

  /// Chi tiết phiếu điểm rèn luyện của sinh viên trong một học kỳ.
  Future<ConductResult> fetchConduct(Object hocKy, String maSinhVien) async {
    final json = await _authPost('sms/w-locdanhsachcauhoidgrl', {
      'nhhk': hocKy,
      'ma_sinh_vien': maSinhVien,
      'is_sinh_vien': true,
      'is_cvht': false,
      'is_can_bo_khoa': false,
    });
    final data = json['data'];
    if (data is Map) {
      return ConductResult.fromJson(Map<String, dynamic>.from(data));
    }
    return ConductResult.fromJson(null);
  }
}
