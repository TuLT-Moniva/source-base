import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppLinearColor {
  static LinearGradient mainGradientButton({Alignment? start, Alignment? end}) {
    return LinearGradient(
      begin: start ?? Alignment.topLeft,
      end: end ?? Alignment.bottomRight,
      colors: [AppColor.colorLinear01, AppColor.colorLinear02],
      stops: const [-0.044, 0.6325],
    );
  }
}
