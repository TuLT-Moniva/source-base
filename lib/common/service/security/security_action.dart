import 'package:flutter/widgets.dart';

import 'security_access_denied.dart';

abstract final class SecurityAction {
  static final _blocked = ValueNotifier(false);

  /// Thay cả Navigator và lớp loading để không thể quay lại nội dung cũ.
  /// Giữ trạng thái suốt phiên, kể cả khi cảnh báo đến trước khung hình đầu.
  static Widget accessGate(Widget? child) => ValueListenableBuilder<bool>(
    valueListenable: _blocked,
    child: child,
    builder: (_, blocked, content) => blocked
        ? const SecurityAccessDenied()
        : content ?? const SizedBox.shrink(),
  );

  static Future<void> _denyAccess() async {
    _blocked.value = true;
  }

  /// App bị chỉnh sửa hoặc chữ ký không khớp cấu hình phát hành.
  static Future<void> onAppIntegrity() => _denyAccess();

  /// Phát hiện hooking khi ứng dụng đang chạy.
  static Future<void> onHooks() => _denyAccess();

  /// Debugger can thiệp vào bản PROD Release.
  static Future<void> onDebugger() => _denyAccess();

  /// Thiết bị Android đã root hoặc iOS đã jailbreak.
  static Future<void> onRoot() => _denyAccess();

  /// Bootloader bị mở khóa hoặc can thiệp, chỉ trên Android.
  static Future<void> onBootloader() => _denyAccess();
}
