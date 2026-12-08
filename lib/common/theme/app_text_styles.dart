import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class TextAppStyle {
  static TextStyle customTextStyle({
    double? fontSize,
    double? lineHeight,
    TextDecoration? textDecoration,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      height: lineHeight,
      color: color ?? AppColor.colorDark,
      fontWeight: fontWeight,
      decoration: textDecoration,
    );
  }

  static TextStyle s20W700() {
    return GoogleFonts.plusJakartaSans(
      color: AppColor.colorDark,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
  }

  static TextStyle s16W700() {
    return GoogleFonts.plusJakartaSans(
      color: AppColor.colorDark,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
  }
}
