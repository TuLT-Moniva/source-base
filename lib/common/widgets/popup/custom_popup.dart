import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

part 'controller.dart';

class CustomPopup {

  static Future<void> onlyText({
    required String title,
    required String message,
    required String titleButton,
    Function()? onTap,
    PopupPriority priority = PopupPriority.low,
    bool barrierDismissible = false,
    bool autoHidePopupWhenTap = true,
}) async{
    GlobalPopupController.instance.show(
      context: Get.context!,
      priority: priority ,
      barrierDismissible: barrierDismissible,
      builder: (_) => Container(),
    );
  }
}