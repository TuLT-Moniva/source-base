/// Service xử lý xác thực sinh trắc học (FaceID / TouchID / Fingerprint).
///
/// Cách dùng:
/// ```dart
/// final bio = BiometricService.instance;
///
/// // Kiểm tra thiết bị hỗ trợ loại nào
/// final type = await bio.getSupportedType(); // "FaceID" / "TouchID" / ""
///
/// // Xác thực (mặc định chỉ cho biometric, không cho nhập mật khẩu máy)
/// final success = await bio.authenticate();
///
/// // Cho phép nhập mật khẩu máy nếu biometric thất bại
/// final success = await bio.authenticate(allowDeviceCredential: true);
/// ```
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Kết quả loại biometric mà thiết bị hỗ trợ.
enum BiometricSupportType {
  faceId,
  touchId,
  none,
}

class BiometricService {
  BiometricService._();
  static final instance = BiometricService._();

  final _auth = LocalAuthentication();

  // ---------------------------------------------------------------------------
  // Kiểm tra quyền và khả năng hỗ trợ
  // ---------------------------------------------------------------------------

  /// Kiểm tra thiết bị có hỗ trợ biometric không (phần cứng).
  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      if (kDebugMode) print('>>> BiometricService.isDeviceSupported error: $e');
      return false;
    }
  }

  /// Kiểm tra đã có biometric nào được đăng ký trên thiết bị chưa
  /// (ví dụ: user đã thêm vân tay hoặc FaceID trong Settings).
  Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (e) {
      if (kDebugMode) print('>>> BiometricService.canCheckBiometrics error: $e');
      return false;
    }
  }

  /// Kiểm tra app đã được cấp quyền sử dụng biometric chưa.
  /// Trả về `true` nếu thiết bị hỗ trợ VÀ đã có biometric đăng ký.
  Future<bool> isAvailable() async {
    final supported = await isDeviceSupported();
    final canCheck = await canCheckBiometrics();
    return supported && canCheck;
  }

  // ---------------------------------------------------------------------------
  // Kiểm tra loại biometric hỗ trợ
  // ---------------------------------------------------------------------------

  /// Lấy danh sách các loại biometric mà thiết bị hỗ trợ.
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      if (kDebugMode) {
        print('>>> BiometricService.getAvailableBiometrics error: $e');
      }
      return [];
    }
  }

  /// Kiểm tra thiết bị hỗ trợ FaceID hay TouchID.
  /// Trả về:
  /// - `BiometricSupportType.faceId` → thiết bị có FaceID
  /// - `BiometricSupportType.touchId` → thiết bị có TouchID / Fingerprint
  /// - `BiometricSupportType.none` → không hỗ trợ
  Future<BiometricSupportType> getSupportedType() async {
    final biometrics = await getAvailableBiometrics();

    if (biometrics.contains(BiometricType.face)) {
      return BiometricSupportType.faceId;
    }

    if (biometrics.contains(BiometricType.fingerprint) ||
        biometrics.contains(BiometricType.strong) ||
        biometrics.contains(BiometricType.weak)) {
      return BiometricSupportType.touchId;
    }

    return BiometricSupportType.none;
  }

  /// Trả về tên hiển thị: "FaceID", "TouchID", hoặc "" nếu không hỗ trợ.
  Future<String> getSupportedTypeName() async {
    final type = await getSupportedType();
    switch (type) {
      case BiometricSupportType.faceId:
        return 'FaceID';
      case BiometricSupportType.touchId:
        return 'TouchID';
      case BiometricSupportType.none:
        return '';
    }
  }

  // ---------------------------------------------------------------------------
  // Xác thực
  // ---------------------------------------------------------------------------

  /// Bật xác thực sinh trắc học.
  ///
  /// - [biometricOnly]: `true` (mặc định) → chỉ cho phép biometric.
  ///   Truyền `false` → cho phép nhập mật khẩu/PIN máy nếu biometric thất bại.
  /// - [reason]: Lý do hiển thị cho user.
  ///
  /// Trả về `true` nếu xác thực thành công, `false` nếu thất bại hoặc bị huỷ.
  Future<bool> authenticate({
    bool biometricOnly = true,
    String reason = 'Vui lòng xác thực để tiếp tục',
  }) async {
    // Kiểm tra trước khi gọi authenticate
    final available = await isAvailable();
    if (!available) {
      if (kDebugMode) print('>>> Biometric không khả dụng trên thiết bị này');
      return false;
    }

    try {
      return await _auth.authenticate(
        localizedReason: reason,
        // Chỉ cho biometric (mặc định), không cho nhập mật khẩu/PIN máy
        biometricOnly: biometricOnly,
        // Tự động retry khi app bị background giữa chừng
        persistAcrossBackgrounding: true,
      );
    } on PlatformException catch (e) {
      if (kDebugMode) print('>>> BiometricService.authenticate error: $e');
      return false;
    }
  }
}
