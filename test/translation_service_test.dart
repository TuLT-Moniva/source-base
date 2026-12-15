// ignore_for_file: avoid_relative_lib_imports

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/common/constants/app_key_local.dart';
import '../lib/common/service/lang/translation_service.dart';
import '../lib/utils/stored/shared_preferences/get.dart';
import '../lib/utils/stored/shared_preferences/set.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => Get.reset());

  test('restores old language codes and serializes rapid changes', () async {
    SharedPreferences.setMockInitialValues({});
    Get.put(await SharedPreferences.getInstance());
    await SetDataToLocal.setString(key: AppKeyLocal.keyLang, data: 'En');
    await CustomLanguage.getCurrentLang();
    expect(TranslationService.locale, const Locale('en', 'US'));
    await Future.wait([CustomLanguage.doChange(), CustomLanguage.doChange()]);
    expect(GetDataFromLocal.getString(key: AppKeyLocal.keyLang), 'en-US');
    expect(TranslationService.locale, const Locale('en', 'US'));
  });

  test(
    'error labels resolve a regional variant and support missing locale',
    () {
      expect(
        TranslationService.translate(const Locale('en', 'GB'), 'error.home'),
        TranslationService.catalog[TranslationService
            .fallbackLocaleEn]!['error.home'],
      );
      expect(
        TranslationService.translate(null, 'error.home'),
        TranslationService.catalog[TranslationService
            .fallbackLocaleVi]!['error.home'],
      );
    },
  );
}
