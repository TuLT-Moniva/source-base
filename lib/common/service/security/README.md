# Bảo mật khi chạy ứng dụng

`lib/app.dart` gọi `unawaited(initSecurity());` trong `handleInit()`. SDK chỉ chạy trên bản **PROD Release** khi có cấu hình cho nền tảng hiện tại và ít nhất một action được bật. DEV, debug và profile bỏ qua khởi tạo.

## Cấu hình từng dự án

Trong `security_config.dart`:

1. Điền `watcherMail` bằng email nhận báo cáo của dự án. Base để trống nên SDK chưa chạy. Bản miễn phí gửi dữ liệu sự kiện bảo mật đến Talsec. Kiểm tra [chính sách sử dụng](https://docs.talsec.app/freerasp/terms-of-service/fair-usage-policy-fup) trước khi kích hoạt.
2. Android cần `androidPackage` và `androidCertificateHashes`. Nhập SHA-256 dạng Base64 của chứng chỉ ký bản cài đặt. Với Google Play App Signing, lấy chứng chỉ ký ứng dụng trên Play Console. Cấu hình ký release của dự án trước khi phát hành.
3. iOS cần `iosBundleIds` và `iosTeamId` khớp với Xcode. Khi đổi application ID hoặc bundle ID bằng công cụ setup, cập nhật lại các ID trong file này.
4. Đặt từng cờ thành `true` hoặc `false`, rồi viết cách xử lý trong `security_action.dart`. Các hàm mặc định rỗng. Tắt một cờ chỉ bỏ qua callback tương ứng. Khi các cờ còn lại vẫn bật, SDK vẫn có thể kiểm tra và gửi sự kiện.
5. Build lại bản PROD Release. Khi thiếu cấu hình, app tiếp tục chạy và bỏ qua SDK.

## Tắt hoặc gỡ

- Tắt toàn bộ bằng cách comment dòng `unawaited(initSecurity());` rồi build lại.
- Gỡ hẳn bằng cách xóa dòng gọi và import `security_service.dart` trong `lib/app.dart`, xóa thư mục này rồi chạy `flutter pub remove freerasp` ở thư mục gốc. Build lại để Flutter cập nhật danh sách plugin native.
