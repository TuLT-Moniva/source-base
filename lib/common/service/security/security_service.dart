import 'package:flutter/foundation.dart';
import 'package:freerasp/freerasp.dart';

import '../../../utils/data_global.dart';
import 'security_action.dart';
import 'security_config.dart';

export 'security_action.dart' show SecurityAction;

Future<void>? _startup;

/// Khởi chạy một lần cho cả vòng đời ứng dụng, chỉ ở bản PROD Release.
Future<void> initSecurity() {
  if (kIsWeb ||
      !kReleaseMode ||
      AppDataGlobal.environment != 'PROD' ||
      !SecurityConfig.hasEnabledChecks) {
    return Future.value();
  }
  return _startup ??= _start();
}

Future<void> _start() async {
  final sdk = Talsec.instance;
  try {
    final config = SecurityConfig.forDevice();
    if (config == null) {
      AppDataGlobal.log.logger.w('Chưa cấu hình freeRASP cho dự án này.');
      return;
    }

    // Đăng ký trước khi start để nhận cả sự kiện lúc ứng dụng vừa mở.
    await sdk.attachListener(
      ThreatCallback(
        onAppIntegrity: _handler(
          SecurityConfig.appIntegrity,
          SecurityAction.onAppIntegrity,
        ),
        onHooks: _handler(SecurityConfig.hooks, SecurityAction.onHooks),
        onDebug: _handler(SecurityConfig.debugger, SecurityAction.onDebugger),
        onPrivilegedAccess: _handler(
          SecurityConfig.root,
          SecurityAction.onRoot,
        ),
        onBootloader: _handler(
          SecurityConfig.bootloader &&
              defaultTargetPlatform == TargetPlatform.android,
          SecurityAction.onBootloader,
        ),
      ),
    );
    await sdk.start(config);
  } catch (error, stackTrace) {
    AppDataGlobal.log.logger.e(
      'Không thể khởi tạo freeRASP',
      error: error,
      stackTrace: stackTrace,
    );
    try {
      await sdk.detachListener();
    } catch (detachError, detachStack) {
      AppDataGlobal.log.logger.e(
        'Không thể hủy lắng nghe freeRASP',
        error: detachError,
        stackTrace: detachStack,
      );
    }
    _startup = null;
  }
}

/// Tắt callback chỉ bỏ qua phản hồi của app, SDK vẫn có thể kiểm tra thiết bị.
VoidCallback? _handler(bool enabled, Future<void> Function() action) {
  if (!enabled) return null;
  return () async {
    try {
      await action();
    } catch (error, stackTrace) {
      AppDataGlobal.log.logger.e(
        'Không thể xử lý sự kiện bảo mật',
        error: error,
        stackTrace: stackTrace,
      );
    }
  };
}
