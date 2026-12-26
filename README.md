# TNUT Portal App

Ứng dụng Flutter (iOS + Android) xem **thời khóa biểu** và **điểm rèn luyện** cổng TNUT (`https://portal.tnut.edu.vn`) cho sinh viên.

> Ứng dụng không chính thức, không liên kết với Trường Đại học Kỹ thuật Công nghiệp (TNUT).

## Tải và cài đặt

Vào mục [**Releases**](../../releases) của repo và tải:

- **iPhone**: file `*-ios-unsigned.ipa` — cài bằng Sideloadly/AltStore (xem hướng dẫn chi tiết trong phần mô tả từng bản phát hành hoặc [`RELEASE_NOTES.md`](RELEASE_NOTES.md)).
- **Android**: file `*-android.apk` — cài trực tiếp trên điện thoại.

## Tính năng

- Tài khoản ứng dụng riêng (đăng ký/đăng nhập cục bộ trên thiết bị; mật khẩu băm SHA-256 có muối, không lưu mật khẩu thô).
- Liên kết tài khoản cổng TNUT: chỉ lưu `access_token`/`refresh_token` (không lưu mật khẩu TNUT), tự động làm mới phiên khi hết hạn.
- **Thời khóa biểu**: chọn học kỳ (mặc định học kỳ hiện tại), chuyển tuần trước/sau, xem lịch theo ngày với tiết, giờ, phòng, giảng viên, cơ sở, nhóm/tổ, ghi chú nghỉ/học bù.
- **Điểm rèn luyện**: chọn học kỳ, xem tổng điểm, xếp loại, ghi chú và chi tiết từng nhóm tiêu chí (tự đánh giá, CVHT, khoa, trường).
- Kéo xuống để làm mới dữ liệu.

## Cấu trúc mã nguồn

```
lib/
  main.dart                 # Khởi động ứng dụng, chuyển giữa đăng nhập và màn hình chính
  models.dart               # Model & parser dữ liệu TKB / điểm rèn luyện
  tnut_api.dart             # Client gọi API cổng TNUT (đăng nhập, refresh token, dữ liệu)
  store.dart                # Tài khoản cục bộ + phiên TNUT theo từng tài khoản
  theme.dart / widgets.dart # Giao diện dùng chung
  screens/
    auth_screen.dart        # Đăng nhập / đăng ký tài khoản ứng dụng
    home_shell.dart         # Bottom navigation 3 tab
    schedule_screen.dart    # Thời khóa biểu
    conduct_screen.dart     # Điểm rèn luyện
    account_screen.dart     # Tài khoản, liên kết/hủy liên kết TNUT, đăng xuất
    link_tnut_screen.dart   # Đăng nhập cổng TNUT để liên kết
test/                       # Unit test model, store, API (MockClient) và widget test
tools/probe-portal.mjs      # Script dò API TNUT (chỉ dùng khi phát triển)
.github/workflows/          # CI (analyze + test) và Release (APK + IPA)
```

## Phát triển

Yêu cầu: Flutter stable (CI dùng 3.50.4).

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Phát hành bản mới

1. Tăng `version:` trong `pubspec.yaml` (ví dụ `1.0.1+2`), cập nhật `RELEASE_NOTES.md`.
2. Chạy workflow **Release** (Actions → Release → Run workflow) hoặc push tag `v1.0.1`.
3. Workflow sẽ chạy test, build APK Android, build iOS không ký (`flutter build ios --release --no-codesign`) và đính kèm file vào GitHub Release.

iOS IPA được build **chưa ký** vì repo không có chứng chỉ Apple Developer; người dùng tự ký lại bằng Apple ID khi cài qua Sideloadly/AltStore (tài khoản miễn phí hết hạn sau 7 ngày).

## Ghi chú bảo mật & dữ liệu

- Ứng dụng chỉ hiển thị dữ liệu của chính tài khoản TNUT đang đăng nhập, gọi trực tiếp API công khai của cổng TNUT.
- Không có máy chủ trung gian; tài khoản ứng dụng và phiên TNUT chỉ lưu trên thiết bị.
- `probe-out/`, `.env.test` đã được `.gitignore` để tránh lộ dữ liệu thử nghiệm.
- Nếu cổng TNUT yêu cầu OTP/2FA khi đăng nhập web, hãy thử đăng nhập trên trình duyệt trước rồi quay lại ứng dụng.
