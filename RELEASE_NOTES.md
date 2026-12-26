# TNUT Portal

Ứng dụng xem **thời khóa biểu** và **điểm rèn luyện** cổng TNUT (https://portal.tnut.edu.vn) trên điện thoại.

> Đây là ứng dụng không chính thức, do sinh viên tự phát triển, không liên kết với Trường Đại học Kỹ thuật Công nghiệp (TNUT).

## Tính năng

- Tạo tài khoản ứng dụng riêng (lưu cục bộ trên thiết bị, mật khẩu được băm có muối).
- Liên kết tài khoản cổng TNUT (MSSV + mật khẩu portal). Ứng dụng **không lưu mật khẩu TNUT**, chỉ lưu phiên đăng nhập để tải dữ liệu.
- **Thời khóa biểu**: chọn học kỳ, chuyển tuần trước/sau, xem lịch theo từng ngày (tiết, giờ, phòng, giảng viên, cơ sở, ghi chú nghỉ/học bù).
- **Điểm rèn luyện**: chọn học kỳ, xem tổng điểm, xếp loại và chi tiết từng nhóm tiêu chí (tự đánh giá, CVHT, khoa, trường).
- Kéo xuống để tải lại dữ liệu.

## Cài đặt trên iPhone (file IPA chưa ký)

File `*-ios-unsigned.ipa` **chưa được ký** bằng chứng chỉ Apple, vì vậy cần tự ký lại bằng Apple ID của bạn trên máy tính:

1. Tải file `.ipa` ở mục **Assets** của bản phát hành này.
2. Trên máy tính (Windows/macOS), cài **Sideloadly** (https://sideloadly.io) hoặc **AltStore** (https://altstore.io).
3. Kết nối iPhone với máy tính, chọn file `.ipa`, nhập Apple ID (tài khoản Apple miễn phí là đủ) rồi bấm **Start** để cài.
4. Trên iPhone, vào **Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị** và tin cậy nhà phát triển (Apple ID của bạn) nếu được yêu cầu.

Lưu ý với tài khoản Apple miễn phí:
- Ứng dụng sẽ hết hạn sau **7 ngày**; cần kết nối lại Sideloadly/AltStore để cài lại (dữ liệu tài khoản ứng dụng vẫn còn nếu không xóa app).
- Tối đa 3 ứng dụng tự ký cùng lúc trên một thiết bị.
- Nếu dùng **AltStore**, nên cài AltServer lên máy tính và bật "Refresh app" để gia hạn tự động khi cùng mạng Wi-Fi.

## Cài đặt trên Android

Tải file `*-android.apk`, mở trên điện thoại và cho phép cài đặt từ nguồn không xác định (Cài đặt → Ứng dụng → Quyền đặc biệt → Cài ứng dụng không rõ nguồn gốc).

## Hướng dẫn sử dụng

1. Mở app, chọn **Đăng ký** để tạo tài khoản ứng dụng (chỉ lưu trên máy).
2. Vào tab **Thời khóa biểu** hoặc **Điểm rèn luyện** → bấm **Liên kết tài khoản TNUT** → nhập MSSV và mật khẩu cổng TNUT.
3. Sau khi liên kết thành công, dữ liệu sẽ được tải trực tiếp từ cổng TNUT.

## Lưu ý

- Dữ liệu chỉ hiển thị cho chính tài khoản TNUT bạn đăng nhập.
- Nếu cổng TNUT yêu cầu OTP/2FA khi đăng nhập web, hãy thử đăng nhập trên trình duyệt trước rồi quay lại ứng dụng.
- Nếu phiên TNUT hết hạn, ứng dụng sẽ báo và bạn chỉ cần liên kết lại.
