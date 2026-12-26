import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tnut_portal_app/main.dart';
import 'package:tnut_portal_app/store.dart';

void main() {
  testWidgets('đăng ký tài khoản ứng dụng và vào màn hình chính', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);

    await tester.pumpWidget(TnutApp(store: store));
    expect(find.text('Đăng nhập'), findsWidgets);

    await tester.tap(find.text('Đăng ký'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Tạo tài khoản'), findsOneWidget);

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'sv001');
    await tester.enterText(fields.at(1), 'Nguyễn Văn A');
    await tester.enterText(fields.at(2), 'matkhau1');
    await tester.enterText(fields.at(3), 'matkhau1');

    final submit = find.widgetWithText(FilledButton, 'Tạo tài khoản');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    for (var i = 0; i < 60 && !store.isLoggedIn; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));

    expect(store.isLoggedIn, isTrue);
    expect(find.text('Thời khóa biểu'), findsWidgets);
    expect(find.text('Điểm rèn luyện'), findsWidgets);
    expect(find.text('Liên kết tài khoản TNUT'), findsWidgets);
  });

  testWidgets('mật khẩu xác nhận không khớp báo lỗi', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);

    await tester.pumpWidget(TnutApp(store: store));
    await tester.tap(find.text('Đăng ký'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'sv002');
    await tester.enterText(fields.at(1), 'Trần Thị B');
    await tester.enterText(fields.at(2), 'matkhau1');
    await tester.enterText(fields.at(3), 'matkhau2');

    final submit = find.widgetWithText(FilledButton, 'Tạo tài khoản');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(find.textContaining('không khớp'), findsOneWidget);
    expect(store.isLoggedIn, isFalse);
  });
}
