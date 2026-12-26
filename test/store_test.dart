import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tnut_portal_app/store.dart';
import 'package:tnut_portal_app/tnut_api.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<AppStore> newStore() async =>
      AppStore(await SharedPreferences.getInstance());

  test('đăng ký, đăng nhập, đăng xuất', () async {
    final store = await newStore();
    expect(store.isLoggedIn, isFalse);

    // Tên quá ngắn / mật khẩu quá ngắn bị từ chối.
    expect(await store.register(username: 'ab', password: '123456'), isNotNull);
    expect(await store.register(username: 'sv001', password: '123'), isNotNull);

    expect(
      await store.register(
        username: 'sv001',
        displayName: 'Nguyễn Văn A',
        password: 'matkhau1',
      ),
      isNull,
    );
    expect(store.isLoggedIn, isTrue);
    expect(store.currentAccount!.displayName, 'Nguyễn Văn A');

    // Trùng tên (không phân biệt hoa thường).
    expect(await store.register(username: 'SV001', password: 'matkhau1'), isNotNull);

    await store.logout();
    expect(store.isLoggedIn, isFalse);

    expect(await store.login(username: 'sv001', password: 'sai'), isNotNull);
    expect(store.isLoggedIn, isFalse);

    expect(await store.login(username: 'SV001', password: 'matkhau1'), isNull);
    expect(store.isLoggedIn, isTrue);
  });

  test('không lưu mật khẩu dạng thô', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);
    await store.register(username: 'sv001', password: 'matkhau1');
    final raw = prefs.getString(AppStore.accountsKey)!;
    expect(raw.contains('matkhau1'), isFalse);
    expect(raw, contains('passwordHash'));
    expect(raw, contains('salt'));
  });

  test('lưu phiên TNUT theo tài khoản và khôi phục sau khi mở lại app', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);
    await store.register(username: 'sv001', password: 'matkhau1');
    const session = TnutSession(
      accessToken: 'acc',
      refreshToken: 'ref',
      userName: 'sv001',
      fullName: 'Nguyễn Văn A',
    );
    await store.linkTnut(session);
    expect(store.isTnutLinked, isTrue);

    final restored = AppStore(prefs);
    expect(restored.isLoggedIn, isTrue);
    expect(restored.tnutSession?.accessToken, 'acc');
    expect(restored.tnutSession?.userName, 'sv001');
    expect(restored.tnutSession?.fullName, 'Nguyễn Văn A');

    await restored.unlinkTnut();
    expect(restored.isTnutLinked, isFalse);
    final again = AppStore(prefs);
    expect(again.isTnutLinked, isFalse);
  });

  test('mỗi tài khoản ứng dụng có phiên TNUT riêng', () async {
    final store = await newStore();
    await store.register(username: 'sv001', password: 'matkhau1');
    await store.linkTnut(
      const TnutSession(
        accessToken: 'a1',
        refreshToken: 'r1',
        userName: 'sv001',
        fullName: 'A',
      ),
    );
    await store.logout();
    await store.register(username: 'sv002', password: 'matkhau2');
    expect(store.isTnutLinked, isFalse);
    await store.linkTnut(
      const TnutSession(
        accessToken: 'a2',
        refreshToken: 'r2',
        userName: 'sv002',
        fullName: 'B',
      ),
    );
    await store.logout();
    expect(await store.login(username: 'sv001', password: 'matkhau1'), isNull);
    expect(store.tnutSession?.accessToken, 'a1');
  });
}
