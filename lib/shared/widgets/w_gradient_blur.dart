import 'package:flutter/material.dart';
import 'package:inspire_blur/inspire_blur.dart';

class WGradientBlur extends StatelessWidget {
  const WGradientBlur({
    super.key,
    required this.maxBlur,
    this.curve = Curves.easeInOut,
    this.strongestAtBottom = false,
  });

  final double maxBlur;
  final Curve curve;
  final bool strongestAtBottom;

  @override
  Widget build(BuildContext context) {
    if (maxBlur <= 0) return const SizedBox.expand();

    final config = strongestAtBottom
        ? InspireBlurConfig.bottomToTop(sigma: maxBlur, fadeCurve: curve)
        : InspireBlurConfig.topToBottom(sigma: maxBlur, fadeCurve: curve);

    return IgnorePointer(child: Inspire.backdropBlur(config: config));
  }
}
