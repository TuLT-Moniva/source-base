import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data_global.dart';
import '../session_token_store.dart';
import 'keys.dart';

class GetDataFromLocal {
  static String? get accessToken => SessionTokenStore.instance.accessToken;

  static Future<String?> getRefreshToken() =>
      SessionTokenStore.instance.readRefreshToken();

  static String getString({required String key}) {
    final prefs = Get.find<SharedPreferences>();
    final encryptKey = AppDataGlobal.aesHelper.encryptText(key);
    final data =
        prefs.get('$storageKeyPrefix$encryptKey') ??
        (prefs.getBool(legacyClearedKey) == true
            ? null
            : prefs.get(encryptKey));

    if (data is! String || data.isEmpty) return '';

    return AppDataGlobal.aesHelper.decryptText(data);
  }

  static bool getBool({required String key, bool defaultValue = false}) {
    final data = getString(key: key);
    if (data.isNotEmpty) return bool.tryParse(data) ?? defaultValue;

    // Một số bản cũ lưu bool trực tiếp với tiền tố chung và tên khóa gốc.
    final legacy = Get.find<SharedPreferences>().get('$storageKeyPrefix$key');
    return legacy is bool ? legacy : defaultValue;
  }

  static int getInt({required String key}) {
    final data = getString(key: key);
    return int.tryParse(data) ?? 0;
  }
}
