import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../styles/color.dart';

class WShimmer extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Color? baseColor;
  final Color? highlightColor;
  final Widget? child;

  const WShimmer({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
    this.child,
  });

  factory WShimmer.circle({
    required double size,
    Color? baseColor,
    Color? highlightColor,
  }) {
    return WShimmer(
      width: size,
      height: size,
      baseColor: baseColor,
      highlightColor: highlightColor,
      borderRadius: BorderRadius.circular(size / 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shimmerBaseColor =
        baseColor ?? WColors.slate500.withValues(alpha: 0.3);
    final shimmerHighlightColor =
        highlightColor ?? WColors.slate500.withValues(alpha: 0.1);

    Widget shimmerChild = child ??
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: WColors.surface,
            borderRadius: borderRadius,
          ),
        );

    return Shimmer.fromColors(
      baseColor: shimmerBaseColor,
      highlightColor: shimmerHighlightColor,
      child: shimmerChild,
    );
  }
}
