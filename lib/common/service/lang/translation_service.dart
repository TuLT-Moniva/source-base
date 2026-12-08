import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/constants/app_key_local.dart';
import '../../../utils/data_global.dart';
import '../../../utils/stored/shared_preferences/get.dart';
import '../../../utils/stored/shared_preferences/set.dart';
import 'translations/en_US.dart';
import 'translations/vi_VN.dart';

class CustomLanguage {
  static Future<void>? _pending;

  // A second tap must see the choice committed by the first tap.
  static Future<void> _enqueue(Future<void> Function() action) {
    final previous = _pending;
    final next = previous == null ? action() : previous.then((_) => action());
    final tail = next.catchError((Object _) {});
    _pending = tail;
    return next.whenComplete(() {
      if (identical(_pending, tail)) _pending = null;
    });
  }

  static Future<void> getCurrentLang() => _enqueue(() async {
    final saved = GetDataFromLocal.getString(key: AppKeyLocal.keyLang);
    final code = saved.trim().toLowerCase().split(RegExp('[-_]')).first;
    await _apply(
      code == 'en'
          ? TranslationService.fallbackLocaleEn
          : TranslationService.fallbackLocaleVi,
    );
  });

  static Future<void> doChange() => _enqueue(() async {
    final english = TranslationService.locale.languageCode != 'en';
    await SetDataToLocal.setString(
      key: AppKeyLocal.keyLang,
      data: english ? 'En' : 'Vi',
    );
    await _apply(
      english
          ? TranslationService.fallbackLocaleEn
          : TranslationService.fallbackLocaleVi,
    );
  });

  static Future<void> _apply(Locale locale) async {
    AppDataGlobal.language.value = locale.languageCode.toUpperCase();
    if (Get.locale == locale) return;
    if (Get.context == null) {
      Get.locale = locale;
    } else {
      await Get.updateLocale(locale);
    }
  }
}

class TranslationService extends Translations {
  static Locale get locale => AppDataGlobal.language.value == 'EN'
      ? fallbackLocaleEn
      : fallbackLocaleVi;
  static const supportedLocales = [fallbackLocaleVi, fallbackLocaleEn];
  static const fallbackLocaleVi = Locale('vi', 'VN');
  static const fallbackLocaleEn = Locale('en', 'US');

  @override
  Map<String, Map<String, String>> get keys => {'vi_VN': vi_VN, 'en_US': en_US};
}
