import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:screen_protector/screen_protector.dart';

import '../../../utils/stored/shared_preferences/get.dart';
import '../../../utils/stored/shared_preferences/set.dart';
import '../../constants/app_key_local.dart';
import '../../theme/app_colors.dart';

/// Che nội dung ứng dụng trong màn hình đa nhiệm trên Android và iOS.
abstract final class PrivacyMode {
  static final _enabled = false.obs;
  static Future<void> _pending = Future.value();

  /// Trạng thái ứng dụng ghi nhận sau khi gọi plugin, mặc định là false
  /// cho đến khi khởi tạo xong. Đọc trong Obx để tự cập nhật giao diện.
  static bool get isEnabled => _enabled.value;

  /// Lần đầu mặc định bật. Các lần sau khôi phục lựa chọn của người dùng.
  static Future<void> init() => _update();

  /// Bật chế độ riêng tư và lưu lựa chọn cho lần mở app tiếp theo.
  static Future<void> on() => setEnabled(true);

  /// Tắt chế độ riêng tư và lưu lựa chọn cho lần mở app tiếp theo.
  static Future<void> off() => setEnabled(false);

  /// Bật khi [enabled] là true, tắt khi là false.
  /// Có thể gán trực tiếp hàm này cho thuộc tính onChanged của Switch.
  static Future<void> setEnabled(bool enabled) => _update(enabled);

  static Future<void> _update([bool? requested]) {
    // Khi người dùng bật/tắt liên tục, xử lý từng yêu cầu theo thứ tự nhận.
    final operation = _pending.then((_) => _apply(requested));
    // Trả lỗi cho nơi gọi và cho phép lần cập nhật tiếp theo chạy tiếp.
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  static Future<void> _apply(bool? requested) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    final enabled =
        requested ??
        GetDataFromLocal.getBool(
          key: AppKeyLocal.keyPrivacyMode,
          defaultValue: true,
        );
    final previous = isEnabled;
    await _applyToDevice(enabled);

    // Khi khởi tạo chỉ cần khôi phục lựa chọn đã lưu.
    if (requested != null) {
      try {
        await SetDataToLocal.setBool(
          key: AppKeyLocal.keyPrivacyMode,
          data: enabled,
        );
      } catch (_) {
        // Nếu ghi lỗi, đưa thiết bị về trạng thái trước khi người dùng gạt nút.
        if (previous != enabled) {
          try {
            await _applyToDevice(previous);
          } catch (_) {
            // Nếu hoàn tác cũng lỗi, hiển thị trạng thái cuối đã áp dụng được.
            _enabled.value = enabled;
            rethrow;
          }
        }
        rethrow;
      }
    }
    _enabled.value = enabled;
  }

  static Future<void> _applyToDevice(bool enabled) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS tự gỡ lớp che khi người dùng quay lại app.
      if (enabled) {
        await ScreenProtector.protectDataLeakageWithColor(AppColor.colorLight);
      } else {
        await ScreenProtector.protectDataLeakageWithColorOff();
      }
      return;
    }

    // Android dùng FLAG_SECURE nên cũng chặn chụp màn hình khi đang dùng app.
    // API Dart của screen_protector 1.5.3 bỏ qua kết quả bool từ Android.
    const channel = MethodChannel('screen_protector');
    final method = enabled ? 'protectDataLeakageOn' : 'protectDataLeakageOff';
    if (await channel.invokeMethod<bool>(method) != true) {
      throw PlatformException(code: 'privacy_mode_failed', message: method);
    }
  }
}
