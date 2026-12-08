/// Logger cho ứng dụng mobile.
/// Chỉ hiển thị log ở debug console, không ghi file.
library;

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:logger/logger.dart';

class LogCustoms {
  /// Singleton
  static final LogCustoms I = LogCustoms._();

  LogCustoms._();
  LogCustoms();

  /// Logger instance — có thể truy cập trực tiếp: AppDataGlobal.log.logger
  late Logger logger;

  bool _initialized = false;

  /// Lấy route hiện tại từ GetX, mặc định "/" nếu chưa có route.
  String get _route => Get.currentRoute.isNotEmpty ? Get.currentRoute : '/';

  /// Khởi tạo logger.
  Future<void> initLog() async {
    if (_initialized) return;
    if (kDebugMode) print('************** Logger Init **************');

    logger = Logger(
      printer: PrettyPrinter(
        methodCount: 1,
        errorMethodCount: 5,
        lineLength: 140,
        colors: true,
        printEmojis: true,
        dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
      ),
    );

    _initialized = true;
  }

  /// Giải phóng tài nguyên (hiện tại không cần cho mobile).
  Future<void> dispose() async {
    _initialized = false;
  }
}
