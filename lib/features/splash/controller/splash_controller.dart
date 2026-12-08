import 'dart:async';

import 'package:get/get.dart';

import '../../../common/service/lang/translation_service.dart';

class SplashController extends GetxController {
  RxString abc = "".obs;

  Future<void> initLoad() async {
    await _loadInitLanguage();
    abc.value = "123";
  }

  Future<void> _loadInitLanguage() async {
    await CustomLanguage.getCurrentLang();
  }

  @override
  void onInit() {
    initLoad();
    super.onInit();
  }
}
