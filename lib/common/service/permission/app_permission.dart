import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../lang/translation_service.dart';

export 'package:permission_handler/permission_handler.dart'
    show PermissionStatus, PermissionStatusGetters;

/// Gọi ngay khi cần dùng tính năng, ví dụ `await AppPermission.camera(context)`.
/// Không cần init. Chỉ khai báo quyền native mà dự án thực sự sử dụng.
enum AppPermission {
  camera(Permission.camera),
  microphone(Permission.microphone),
  photos(Permission.photos),
  location(Permission.locationWhenInUse),
  notification(Permission.notification);

  const AppPermission(this._permission);
  final Permission _permission;

  static final _device = DeviceInfoPlugin();
  static final _pending = <AppPermission, Future<PermissionStatus>>{};
  static Future<void>? _queue;

  /// Chỉ đọc trạng thái hiện tại, không hỏi người dùng hay lưu vào local.
  Future<PermissionStatus> get status => _access(ask: false);

  /// Kiểm tra nhanh, không hiện hộp thoại.
  Future<bool> get isAllowed async => _usable(await status);

  /// Trả về true nếu có thể dùng tính năng. Truyền context để đề nghị mở
  /// Cài đặt khi hệ điều hành không cho phép hỏi lại.
  Future<bool> call([BuildContext? context]) async =>
      _usable(await request(context));

  bool _usable(PermissionStatus result) =>
      result.isGranted ||
      (this == photos && result.isLimited) ||
      (this == notification && result.isProvisional);

  /// Lấy kết quả chi tiết. Gộp các lần bấm liên tiếp cho cùng một quyền
  /// và xử lý lần lượt để không mở hai hộp thoại hệ thống cùng lúc.
  Future<PermissionStatus> request([BuildContext? context]) {
    return _pending.putIfAbsent(this, () {
      final operation = (_queue ?? Future<void>.value()).then((_) async {
        if (context != null && !context.mounted) return PermissionStatus.denied;
        final result = await _access(ask: true);
        if (result.isPermanentlyDenied && context != null && context.mounted) {
          await _suggestSettings(context);
        }
        return result;
      });
      _queue = operation.then<void>((_) {}, onError: (Object _) {});
      return operation.whenComplete(() {
        _pending.remove(this);
        if (_pending.isEmpty) _queue = null;
      });
    });
  }

  Future<PermissionStatus> _access({required bool ask}) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return PermissionStatus.denied;
    }
    try {
      var permission = _permission;
      final android = defaultTargetPlatform == TargetPlatform.android;
      // Trước Android 13, đọc ảnh dùng READ_EXTERNAL_STORAGE.
      if (android &&
          this == photos &&
          (await _device.androidInfo).version.sdkInt < 33) {
        permission = Permission.storage;
      }
      final current = await permission.status;
      if (!current.isDenied) return current;
      // Android 12 trở xuống chỉ cho bật lại thông báo trong Cài đặt.
      if (android &&
          this == notification &&
          (await _device.androidInfo).version.sdkInt < 33) {
        return PermissionStatus.permanentlyDenied;
      }
      return ask ? await permission.request() : current;
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('AppPermission.$name: ${e.code}');
    } on MissingPluginException {
      if (kDebugMode) debugPrint('AppPermission.$name: cần build lại plugin.');
    }
    return PermissionStatus.denied;
  }

  /// Mở cài đặt ứng dụng. Kết quả chỉ cho biết có mở được trang hay không.
  static Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> _suggestSettings(BuildContext context) async {
    final open = await showDialog<bool>(
      context: context,
      builder: (dialog) {
        String label(String key) => TranslationService.translate(
          Localizations.localeOf(dialog),
          'permission.$key',
        );
        return AlertDialog(
          title: Text(label(name)),
          content: Text(label('blocked')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(label('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(label('settings')),
            ),
          ],
        );
      },
    );
    if (open == true) await openSettings();
  }
}
