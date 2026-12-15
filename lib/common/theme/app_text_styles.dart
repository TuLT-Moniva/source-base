import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class TextAppStyle {
  /// Gắn một lần ở gốc ứng dụng để các widget Text dùng chung cách co giãn chữ.
  static Widget responsiveBuilder(BuildContext context, Widget? child) {
    final media = MediaQuery.of(context);
    final shortSide = media.size.shortestSide;
    // Lấy cạnh ngắn 390 làm mốc để chữ không đổi cỡ khi xoay máy.
    // Riêng phần điều chỉnh theo màn hình chỉ giảm tối đa 5% hoặc tăng tối đa 15%.
    final factor = shortSide > 0 ? (shortSide / 390).clamp(0.95, 1.15) : 1.0;
    return MediaQuery(
      data: media.copyWith(
        textScaler: factor == 1
            ? media.textScaler
            : _ResponsiveTextScaler(media.textScaler, factor),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }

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

  /// 20 là cỡ thiết kế. Text tự áp dụng hệ số khi hiển thị, nên không nhân thêm ở đây.
  static TextStyle s20W700() =>
      customTextStyle(fontSize: 20, fontWeight: FontWeight.w700);

  static TextStyle s16W700() =>
      customTextStyle(fontSize: 16, fontWeight: FontWeight.w700);
}

class _ResponsiveTextScaler extends TextScaler {
  const _ResponsiveTextScaler(this.system, this.factor);

  final TextScaler system;
  final double factor;

  // Điều chỉnh theo màn hình trước, rồi áp dụng cỡ chữ trợ năng của hệ thống.
  @override
  double scale(double fontSize) => system.scale(fontSize * factor);

  // API cũ cần một hệ số ước lượng; Text dùng scale() cho từng cỡ chữ.
  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _ResponsiveTextScaler &&
      other.system == system &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}
