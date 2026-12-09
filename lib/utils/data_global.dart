import 'package:get/get.dart';

import '../common/service/encrypt/encrypt.dart';
import '../common/service/logger/log.dart';

class AppDataGlobal {
  static String environment = '';

  // Ngôn ngữ hiện tại của App
  static RxString language = ''.obs;

  static RxBool isNeedUpdate = false.obs;
  static final appName = ''.obs;
  static RxString version = "".obs;

  static String get appVerWithEnv {
    switch (environment.toUpperCase()) {
      case 'DEV':
        return '${version.value} (DEV)';
      case 'PROD':
        return version.value;
      case 'UAT':
        return '${version.value} (UAT)';
      default:
        return '${version.value} ()';
    }
  }

  static LogCustoms log = LogCustoms();

  /// Mã hoá dữ liệu để ghi log
  /// Lưu ý key tối đa 16 kí tự
  static AESHelper aesHelper = AESHelper('input-your-key');
}
