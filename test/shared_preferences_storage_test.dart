// Keep app imports relative so this test also works after a package rename.
// ignore_for_file: avoid_relative_lib_imports

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/common/constants/app_key_local.dart';
import '../lib/utils/data_global.dart';
import '../lib/utils/stored/shared_preferences/get.dart';
import '../lib/utils/stored/shared_preferences/set.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => Get.reset());

  test(
    'clearAll removes storage values and preserves host preferences',
    () async {
      final aes = AppDataGlobal.aesHelper;
      final legacyLanguageKey = aes.encryptText(AppKeyLocal.keyLang);
      SharedPreferences.setMockInitialValues({
        'host.theme': 'dark',
        AppKeyLocal.keyLang: 'host language',
        legacyLanguageKey: aes.encryptText('Vi'),
      });
      final prefs = Get.put(await SharedPreferences.getInstance());
      final originalKeys = prefs.getKeys();
      expect(GetDataFromLocal.getString(key: AppKeyLocal.keyLang), 'Vi');

      await SetDataToLocal.setString(key: AppKeyLocal.keyLang, data: 'En');
      await SetDataToLocal.setBool(key: 'remember', data: true);
      await SetDataToLocal.setInt(key: 'launchCount', data: 2);
      final newKeys = prefs.getKeys().difference(originalKeys);

      expect(GetDataFromLocal.getString(key: AppKeyLocal.keyLang), 'En');
      expect(GetDataFromLocal.getBool(key: 'remember'), isTrue);
      expect(GetDataFromLocal.getInt(key: 'launchCount'), 2);
      expect(newKeys, hasLength(3));

      await SetDataToLocal.clearAll();
      await prefs.reload();

      expect(prefs.getString('host.theme'), 'dark');
      expect(prefs.getString(AppKeyLocal.keyLang), 'host language');
      expect(prefs.containsKey(legacyLanguageKey), isFalse);
      expect(prefs.getKeys().intersection(newKeys), isEmpty);
      expect(GetDataFromLocal.getString(key: AppKeyLocal.keyLang), isEmpty);
      expect(GetDataFromLocal.getBool(key: 'remember'), isFalse);
      expect(GetDataFromLocal.getInt(key: 'launchCount'), 0);
    },
  );

  test('custom legacy values are readable until storage is cleared', () async {
    const key = 'customSetting';
    final aes = AppDataGlobal.aesHelper;
    final legacyKey = aes.encryptText(key);
    final legacyValue = aes.encryptText('saved value');
    SharedPreferences.setMockInitialValues({legacyKey: legacyValue});
    final prefs = Get.put(await SharedPreferences.getInstance());

    expect(GetDataFromLocal.getString(key: key), 'saved value');

    await SetDataToLocal.clearAll();
    await prefs.reload();

    expect(GetDataFromLocal.getString(key: key), isEmpty);
    expect(prefs.getString(legacyKey), legacyValue);

    await SetDataToLocal.setString(key: key, data: 'new value');
    expect(GetDataFromLocal.getString(key: key), 'new value');

    await SetDataToLocal.clearAll();
    await prefs.reload();

    expect(GetDataFromLocal.getString(key: key), isEmpty);
  });

  test('a write started after clearAll can replace a cleared value', () async {
    const key = 'customSetting';
    SharedPreferences.setMockInitialValues({});
    final prefs = Get.put(await SharedPreferences.getInstance());
    await SetDataToLocal.setString(key: key, data: 'before clear');

    final clear = SetDataToLocal.clearAll();
    final write = SetDataToLocal.setString(key: key, data: 'after clear');
    await Future.wait([clear, write]);
    await prefs.reload();

    expect(GetDataFromLocal.getString(key: key), 'after clear');
  });
}
