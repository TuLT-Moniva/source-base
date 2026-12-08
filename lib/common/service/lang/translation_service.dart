import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/constants/app_key_local.dart';
import '../../../utils/data_global.dart';
import '../../../utils/stored/shared_preferences/get.dart';
import '../../../utils/stored/shared_preferences/set.dart';
import 'translations/en_US.dart';
import 'translations/vi_VN.dart';

class CustomLanguage {
  static Future<void> getCurrentLang() async {
    final lang = GetDataFromLocal.getString(key: AppKeyLocal.keyLang);
    lang == 'En'
        ? Get.updateLocale(TranslationService.fallbackLocaleEn)
        : Get.updateLocale(TranslationService.fallbackLocaleVi);

    AppDataGlobal.language.value = lang.toUpperCase();
  }

  static Future<void> doChange() async {
    final lang = GetDataFromLocal.getString(key: AppKeyLocal.keyLang);
    if (lang == 'En') {
      Get.updateLocale(TranslationService.fallbackLocaleVi);
      await SetDataToLocal.setString(key: AppKeyLocal.keyLang, data: 'Vi');
      AppDataGlobal.language.value = "VI";
    } else {
      Get.updateLocale(TranslationService.fallbackLocaleEn);
      await SetDataToLocal.setString(key: AppKeyLocal.keyLang, data: 'En');
      AppDataGlobal.language.value = "EN";
    }
  }
}

class TranslationService extends Translations {
  static Locale? get locale => Get.deviceLocale;
  static const fallbackLocaleVi = Locale('vi', 'VN');
  static const fallbackLocaleEn = Locale('en', 'US');

  @override
  Map<String, Map<String, String>> get keys => {'vi_VN': vi_VN, 'en_US': en_US};
}
