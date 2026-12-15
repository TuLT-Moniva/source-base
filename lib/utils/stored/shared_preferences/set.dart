import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../common/constants/app_key_local.dart';
import '../../data_global.dart';
import '../session_token_store.dart';
import 'keys.dart';

class SetDataToLocal {
  static Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
  }) => SessionTokenStore.instance.save(
    accessToken: accessToken,
    refreshToken: refreshToken,
  );

  static Future<void> clearSession() => SessionTokenStore.instance.clear();

  static Future<void> setString({
    required String key,
    required String data,
  }) async {
    final prefs = Get.find<SharedPreferences>();
    final encryptKey = AppDataGlobal.aesHelper.encryptText(key);
    final encrypt = AppDataGlobal.aesHelper.encryptText(data);
    try {
      if (!await prefs.setString('$storageKeyPrefix$encryptKey', encrypt)) {
        throw StateError('Không thể lưu dữ liệu cục bộ');
      }
    } catch (_) {
      // SharedPreferences cập nhật bộ nhớ đệm trước khi ghi xuống đĩa.
      await prefs.reload();
      rethrow;
    }
  }

  static Future<void> setBool({required String key, required bool data}) async {
    await setString(key: key, data: data.toString());
  }

  static Future<void> setInt({required String key, required int data}) async {
    await setString(key: key, data: data.toString());
  }

  static Future<void> clearAll() async {
    final prefs = Get.find<SharedPreferences>();
    final legacyLanguageKey = AppDataGlobal.aesHelper.encryptText(
      AppKeyLocal.keyLang,
    );
    final keys = prefs.getKeys().where(
      (key) =>
          key == legacyLanguageKey ||
          (key.startsWith(storageKeyPrefix) && key != legacyClearedKey),
    );

    try {
      // Custom legacy keys cannot be distinguished from host preferences.
      final cleared = await Future.wait([
        prefs.setBool(legacyClearedKey, true),
        ...keys.map(prefs.remove),
      ]);
      if (cleared.contains(false)) {
        throw StateError('Could not clear storage preferences');
      }
    } catch (_) {
      // SharedPreferences updates its cache before persistence completes.
      await prefs.reload();
      rethrow;
    }
  }
}
