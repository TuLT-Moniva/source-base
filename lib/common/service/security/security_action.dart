/// Mỗi dự án tự quyết định cách phản hồi. Mặc định các hàm đều rỗng.
abstract final class SecurityAction {
  /// App bị chỉnh sửa hoặc chữ ký không khớp cấu hình phát hành.
  static Future<void> onAppIntegrity() async {}

  /// Phát hiện hooking khi ứng dụng đang chạy.
  static Future<void> onHooks() async {}

  /// Debugger can thiệp vào bản PROD Release.
  static Future<void> onDebugger() async {}

  /// Thiết bị Android đã root hoặc iOS đã jailbreak.
  static Future<void> onRoot() async {}

  /// Bootloader bị mở khóa hoặc can thiệp, chỉ trên Android.
  static Future<void> onBootloader() async {}
}
