import 'package:get/get.dart';

class SplashController extends GetxController {
  RxString abc = "".obs;

  Future<void> initLoad() async {
    abc.value = "123";
  }

  @override
  void onInit() {
    initLoad();
    super.onInit();
  }
}
