import 'dart:ui';
import 'package:get/get.dart';

import '../../../common/constants/app_key_local.dart';
import '../../../utils/data_global.dart';
import '../../../utils/stored/shared_preferences/get.dart';
import '../../../utils/stored/shared_preferences/set.dart';
import 'translations/en_US.dart';
import 'translations/vi_VN.dart';

class CustomLanguage {
  static Future<void>? _pending;

  // Xử lý lần lượt để mỗi yêu cầu thấy kết quả của lần chuyển trước.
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
    await _apply(TranslationService.resolve(saved));
  });

  /// Chọn đúng ngôn ngữ, kể cả khi người dùng nhấn nhiều lần.
  static Future<void> setLocale(Locale locale) => _enqueue(() async {
    if (!TranslationService.catalog.containsKey(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Ngôn ngữ chưa đăng ký');
    }
    await _saveAndApply(locale);
  });

  /// Giữ cách gọi cũ: chuyển sang ngôn ngữ tiếp theo trong danh sách.
  static Future<void> doChange() => _enqueue(() async {
    final locales = TranslationService.supportedLocales;
    final index = locales.indexOf(TranslationService.locale);
    await _saveAndApply(locales[(index + 1) % locales.length]);
  });

  static Future<void> _saveAndApply(Locale locale) async {
    await SetDataToLocal.setString(
      key: AppKeyLocal.keyLang,
      data: locale.toLanguageTag(),
    );
    await _apply(locale);
  }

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
  static const fallbackLocaleVi = Locale('vi', 'VN');
  static const fallbackLocaleEn = Locale('en', 'US');

  static final catalog = Map<Locale, Map<String, String>>.unmodifiable({
    fallbackLocaleVi: vi_VN,
    fallbackLocaleEn: en_US,
  });
  static final supportedLocales = List<Locale>.unmodifiable(catalog.keys);

  static Locale get locale => Get.locale ?? fallbackLocaleVi;

  /// Đọc cả mã cũ (En, Vi) và mã có vùng (en_US, en-US).
  static Locale resolve(String value) {
    final tag = value.trim().replaceAll('_', '-').toLowerCase();
    final language = tag.split('-').first;
    Locale? sameLanguage;
    for (final locale in supportedLocales) {
      if (locale.toLanguageTag().toLowerCase() == tag) return locale;
      if (locale.languageCode == language) sameLanguage ??= locale;
    }
    return sameLanguage ?? fallbackLocaleVi;
  }

  static String translate(Locale? locale, String key) =>
      catalog[resolve(locale?.toLanguageTag() ?? '')]?[key] ??
      catalog[fallbackLocaleVi]![key] ??
      key;

  @override
  Map<String, Map<String, String>> get keys => {
    for (final entry in catalog.entries) entry.key.toString(): entry.value,
  };
}
