import 'package:get/get.dart';

import '../../../utils/stored/shared_preferences/init.dart';
import 'environment/Configuration.Debug.dart';
import 'environment/Configuration.PROD.dart';
import 'environment/Configuration.STAG.dart';
import 'environment/Configuration.UAT.dart';

class EnvConfiguration {
  static Future<void> initConfig({required String environment}) async {
    await Get.putAsync(() => StorageService().init());

    switch (environment) {
      case 'dev':
        debugAppSettings();
        return;
      case 'prod':
        productAppSettings();
        return;
      case 'uat':
        uatAppSettings();
        return;
      case 'stag':
        stagAppSettings();
        return;
      default:
        debugAppSettings();
        return;
    }
  }
}
