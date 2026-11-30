import 'package:flutter/painting.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// Figma frames are 430 wide; the ScreenUtil design size is 375.
const double _ratio = 375 / 430;

extension FigmaScale on num {
  double get fw => (this * _ratio).w;

  double get fr => (this * _ratio).r;

  double get fixed => this * _ratio;
}

extension FigmaTextScale on TextStyle {
  TextStyle get figma => copyWith(fontSize: fontSize! * _ratio);
}
