import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data_global.dart';

class SetDataToLocal {
  static Future<void> setString({
    required String key,
    required String data,
  }) async {
    final prefs = Get.find<SharedPreferences>();
    final encryptKey = AppDataGlobal.aesHelper.encryptText(key);
    final encrypt = AppDataGlobal.aesHelper.encryptText(data);
    await prefs.setString(encryptKey, encrypt);
  }

  static Future<void> setBool({
    required String key,
    required bool data,
  }) async {
    await setString(key: key, data: data.toString());
  }

  static Future<void> setInt({
    required String key,
    required int data,
  }) async {
    await setString(key: key, data: data.toString());
  }

  static Future<void> clearAll() async {
    final prefs = Get.find<SharedPreferences>();
    await prefs.clear();
  }
}
