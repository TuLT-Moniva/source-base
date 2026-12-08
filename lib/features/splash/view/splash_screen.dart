import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/constants/app_images.dart';
import '../controller/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
        width: Get.width,
        height: Get.height,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(AppImages.background),
            fit: BoxFit.fill,
          ),
        ),
        // child: Column(
        //   mainAxisSize: MainAxisSize.max,
        //   children: [
        //     if (AppDataGlobal.isLogin.value)
        //       spaceVertical(height: Get.height / 2 + 40),
        //     if (AppDataGlobal.isLogin.value)
        //       CircularProgressIndicator(
        //         color: AppColor.colorLight.withOpacity(0.5),
        //       ),
        //     const Spacer(),
        //     CustomText.text(
        //       text: 'Powered by GoTRUST',
        //       style: GoogleFonts.ptSansCaption().copyWith(
        //         color: AppColor.colorLight,
        //         fontSize: 16,
        //       ),
        //     ),
        //     spaceVertical(height: AppDataGlobal.safeBottom),
        //   ],
        // ),
    );
  }
}
