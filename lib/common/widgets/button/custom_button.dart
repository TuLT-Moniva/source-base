import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_linear_colors.dart';
import '../text/custom_text.dart';

class CustomButton {
  static Widget common({
    required String title,
    Function()? onTap,
    bool disableButton = false,
    double? height,
    double? width,
    Color? backgroundColor,
    Color? borderColor,
    Color? titleColor,
    double? borderRadius,
    int? maxLine,
    bool isBoxShadow = false,
  }) {
    return Semantics(
      button: true,
      enabled: !disableButton,
      child: GestureDetector(
        onTap: disableButton ? null : onTap,
        child: Container(
          height: height ?? 46,
          width: width ?? double.infinity,
          decoration: BoxDecoration(
            color: disableButton
                ? AppColor.colorDisableButton
                : backgroundColor ?? AppColor.colorButton,
            gradient: disableButton || backgroundColor != null
                ? null
                : AppLinearColor.mainGradientButton(),
            border: borderColor != null ? Border.all(color: borderColor) : null,
            borderRadius: BorderRadius.circular(borderRadius ?? 12),
            boxShadow: isBoxShadow
                ? [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.4),
                      spreadRadius: 0.5,
                      blurRadius: 0.5,
                      offset: const Offset(0, 0.5),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: CustomText.text(
              text: title,
              maxLine: maxLine ?? 1,
              textAlign: TextAlign.center,
              colorText: titleColor ?? AppColor.colorLight,
            ),
          ),
        ),
      ),
    );
  }
}
