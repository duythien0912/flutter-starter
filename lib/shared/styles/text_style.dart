import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'color.dart';

class WTextStyle {
  WTextStyle._();

  static const Color defaultTextColor = WColors.slate950;

  static TextStyle get headingLarge => TextStyle(
        letterSpacing: 0,
        fontSize: 24.sp,
        fontWeight: FontWeight.bold,
        height: 1.2,
        color: defaultTextColor,
      );

  static TextStyle get headingMedium => TextStyle(
        letterSpacing: 0,
        fontSize: 20.sp,
        fontWeight: FontWeight.bold,
        height: 1.2,
        color: defaultTextColor,
      );

  static TextStyle get headingSmall => TextStyle(
        letterSpacing: 0,
        fontSize: 18.sp,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: defaultTextColor,
      );

  static TextStyle get titleXl => TextStyle(
        letterSpacing: 0,
        fontSize: 23.sp,
        fontWeight: FontWeight.w600,
        height: 32 / 23,
        color: defaultTextColor,
      );

  static TextStyle get titleLg => TextStyle(
        letterSpacing: 0,
        fontSize: 19.sp,
        fontWeight: FontWeight.w600,
        height: 28 / 19,
        color: defaultTextColor,
      );

  static TextStyle get caption => TextStyle(
        letterSpacing: 0,
        fontSize: 13.sp,
        fontWeight: FontWeight.normal,
        height: 20 / 13,
        color: defaultTextColor,
      );

  static TextStyle get captionXs => TextStyle(
        letterSpacing: 0,
        fontSize: 11.sp,
        fontWeight: FontWeight.normal,
        height: 16 / 11,
        color: defaultTextColor,
      );

  static TextStyle get bodyLarge => TextStyle(
        letterSpacing: 0,
        fontSize: 16.sp,
        fontWeight: FontWeight.normal,
        height: 1.5,
        color: defaultTextColor,
      );

  static TextStyle get bodyMedium => TextStyle(
        letterSpacing: 0,
        fontSize: 14.sp,
        fontWeight: FontWeight.normal,
        height: 1.5,
        color: defaultTextColor,
      );

  static TextStyle get bodySmall => TextStyle(
        letterSpacing: 0,
        fontSize: 12.sp,
        fontWeight: FontWeight.normal,
        height: 1.4,
        color: defaultTextColor,
      );

  static TextStyle get bodyTiny => TextStyle(
        letterSpacing: 0,
        fontSize: 10.sp,
        fontWeight: FontWeight.normal,
        height: 1.4,
        color: defaultTextColor,
      );

  static TextStyle get labelLarge => TextStyle(
        letterSpacing: 0,
        fontSize: 16.sp,
        fontWeight: FontWeight.w500,
        height: 1.0,
        color: defaultTextColor,
      );

  static TextStyle get labelSmall => TextStyle(
        letterSpacing: 0,
        fontSize: 12.sp,
        fontWeight: FontWeight.w500,
        height: 1.0,
        color: defaultTextColor,
      );

  static TextStyle get headingLargePrimary => headingLarge.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get headingMediumPrimary => headingMedium.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get headingSmallPrimary => headingSmall.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get bodyLargePrimary => bodyLarge.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get bodyMediumPrimary => bodyMedium.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get bodySmallPrimary => bodySmall.copyWith(
        color: defaultTextColor,
      );

  static TextStyle get headingLargeWhite => headingLarge.copyWith(
        color: WColors.white,
      );

  static TextStyle get headingMediumWhite => headingMedium.copyWith(
        color: WColors.white,
      );

  static TextStyle get headingSmallWhite => headingSmall.copyWith(
        color: WColors.white,
      );

  static TextStyle get bodyLargeWhite => bodyLarge.copyWith(
        color: WColors.white,
      );

  static TextStyle get bodyMediumWhite => bodyMedium.copyWith(
        color: WColors.white,
      );

  static TextStyle get bodySmallWhite => bodySmall.copyWith(
        color: WColors.white,
      );

  static TextStyle get headingLargeBrand => headingLarge.copyWith(
        color: WColors.primary,
      );

  static TextStyle get bodyMediumBrand => bodyMedium.copyWith(
        color: WColors.primary,
      );

  static TextStyle get labelLargeBrand => labelLarge.copyWith(
        color: WColors.primary,
      );
}

extension FontFamilyEx on TextStyle {
  TextStyle get regular => copyWith(
        fontWeight: FontWeight.w400,
        fontVariations: const [
          FontVariation('wght', 400),
        ],
      );

  TextStyle get medium => copyWith(
        fontWeight: FontWeight.w500,
        fontVariations: const [
          FontVariation('wght', 500),
        ],
      );

  TextStyle get semiBold => copyWith(
        fontWeight: FontWeight.w600,
        fontVariations: const [
          FontVariation('wght', 600),
        ],
      );

  TextStyle get bold => copyWith(
        fontWeight: FontWeight.w700,
        fontVariations: const [
          FontVariation('wght', 700),
        ],
      );
  TextStyle get tabularFigures => copyWith(
        fontFeatures: [const FontFeature.tabularFigures()],
      );
}
