import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data_global.dart';

class GetDataFromLocal {
  static String getString({required String key}) {
    final prefs = Get.find<SharedPreferences>();
    final encryptKey = AppDataGlobal.aesHelper.encryptText(key);
    final data = prefs.getString(encryptKey);

    // Key chưa tồn tại → trả về rỗng, không decrypt
    if (data == null || data.isEmpty) return '';

    return AppDataGlobal.aesHelper.decryptText(data);
  }

  static bool getBool({required String key}) {
    final data = getString(key: key);
    return data == 'true';
  }

  static int getInt({required String key}) {
    final data = getString(key: key);
    return int.tryParse(data) ?? 0;
  }
}
