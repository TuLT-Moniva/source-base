import 'package:flutter/foundation.dart';
import 'package:freerasp/freerasp.dart';

/// Cập nhật các giá trị này khi sao chép base sang dự án mới.
abstract final class SecurityConfig {
  // Email nhận báo cáo của Talsec. Để trống để bỏ qua khởi tạo SDK.
  static const watcherMail = '';

  // Dùng ID dự kiến để phát hiện khi app bị đổi tên gói và ký lại.
  static const androidPackage = 'com.moniva.sourceBase';
  // SHA-256 dạng Base64 của chứng chỉ ký bản phân phối (Play App Signing).
  static const androidCertificateHashes = <String>[];
  // Lệnh đổi ID chỉ cập nhật phần tử đầu tiên (Runner), giữ nguyên ID phụ.
  static const iosBundleIds = ['com.moniva.sourceBase'];
  static const iosTeamId = 'BJLTQD36RP';

  // Đổi từng cờ thành false để bỏ qua action tương ứng.
  static const appIntegrity = true; // App bị chỉnh sửa hoặc ký lại.
  static const hooks = true; // Phát hiện hooking khi ứng dụng đang chạy.
  static const debugger = true; // Debugger can thiệp vào bản PROD Release.
  static const root = true; // Thiết bị Android đã root hoặc iOS đã jailbreak.
  static const bootloader = true; // Chỉ áp dụng cho Android.

  static bool get hasEnabledChecks =>
      appIntegrity ||
      hooks ||
      debugger ||
      root ||
      (defaultTargetPlatform == TargetPlatform.android && bootloader);

  static TalsecConfig? forDevice() {
    if (watcherMail.trim().isEmpty) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (androidCertificateHashes.isEmpty) return null;
        return TalsecConfig(
          watcherMail: watcherMail,
          androidConfig: AndroidConfig(
            packageName: androidPackage,
            certificateHashes: androidCertificateHashes,
          ),
        );
      case TargetPlatform.iOS:
        if (iosBundleIds.isEmpty || iosTeamId.isEmpty) return null;
        return TalsecConfig(
          watcherMail: watcherMail,
          iosConfig: IOSConfig(
            appBundleIds: iosBundleIds,
            appTeamId: iosTeamId,
          ),
        );
      default:
        return null;
    }
  }
}
