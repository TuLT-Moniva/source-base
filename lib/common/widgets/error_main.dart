import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_pages.dart';
import '../constants/app_images.dart';
import '../theme/app_text_styles.dart';

class ErrorMainWidget extends StatelessWidget {
  String exception;

  ErrorMainWidget(this.exception, {super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        width: Get.width,
        height: Get.height,
        color: const Color(0xFFfdd100),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            const SizedBox(
              height: 40,
            ),
            SizedBox(
              height: Get.height / 2,
              width: Get.width,
              child: Image(
                image: AssetImage(AppImages.errorMain),
                fit: BoxFit.fill,
              ),
            ),
            Text('Có lỗi xảy ra', style: TextAppStyle.s20W700()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Text(
                exception,
                style: TextAppStyle.s16W700(),
                maxLines: 8,
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            GestureDetector(
              onTap: () => Get.offAllNamed(Routes.splash),
              child: Container(
                width: 250,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    'Về Trang chủ',
                    style: TextAppStyle.s16W700(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
