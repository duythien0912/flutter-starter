import 'dart:math' as math;

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../styles/color.dart';
import 'w_shimmer.dart';

const double kRatioMultiplier = 2;
const int kCacheImageWidth = 1200;

class WImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool isCircle;
  final Widget? placeholder;
  final double? placeholderSize;
  final Widget? errorWidget;
  final Color? shimmerBaseColor;
  final Color? shimmerHighlightColor;
  final Alignment? alignment;
  final bool enableDiskCache;

  const WImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.isCircle = false,
    this.placeholder,
    this.placeholderSize,
    this.errorWidget,
    this.shimmerBaseColor,
    this.shimmerHighlightColor,
    this.alignment,
    this.enableDiskCache = true,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return _wrapClip(errorWidget ?? _buildDefaultErrorWidget());
    }

    Widget image = ExtendedImage.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment ?? Alignment.center,
      cache: enableDiskCache,
      printError: false,
      clearMemoryCacheWhenDispose: true,
      enableLoadState: false,
      cacheWidth: _toCacheDimension(width),
      loadStateChanged: (state) {
        switch (state.extendedImageLoadState) {
          case LoadState.loading:
            return placeholder ?? _buildDefaultPlaceholder();
          case LoadState.completed:
            return null;
          case LoadState.failed:
            return errorWidget ?? _buildDefaultErrorWidget();
        }
      },
    );

    return _wrapClip(image);
  }

  int _toCacheDimension(double? logicalPixels) {
    if (logicalPixels != null && logicalPixels.isInfinite) {
      return (1.sw * kRatioMultiplier).round();
    }

    if (logicalPixels == null || logicalPixels <= 0 || logicalPixels.isNaN) {
      return kCacheImageWidth;
    }

    return math.max(1, (logicalPixels * kRatioMultiplier).round());
  }

  Widget _wrapClip(Widget child) {
    if (isCircle) {
      child = ClipOval(child: child);
    } else if (borderRadius != null) {
      child = ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }

  Widget _buildDefaultPlaceholder() {
    if (isCircle) {
      return WShimmer.circle(
        size: width ?? height ?? 48.sp,
        baseColor: shimmerBaseColor,
        highlightColor: shimmerHighlightColor,
      );
    }

    return WShimmer(
      width: width ?? placeholderSize,
      height: height ?? placeholderSize,
      borderRadius: borderRadius,
      baseColor: shimmerBaseColor,
      highlightColor: shimmerHighlightColor,
    );
  }

  Widget _buildDefaultErrorWidget() {
    final raw = (width != null && height != null)
        ? (width! < height! ? width! * 0.25 : height! * 0.25)
        : 24.sp;
    final size = raw.isFinite && raw > 0 ? raw : 24.sp;

    final errorIcon = Icon(
      Icons.broken_image_outlined,
      key: ValueKey('broken_image'),
      size: size,
      color: WColors.slate500,
    );

    if (isCircle) {
      return Container(
        width: width ?? double.infinity,
        height: height ?? double.infinity,
        decoration: const BoxDecoration(
          color: WColors.slate200,
          shape: BoxShape.circle,
        ),
        child: Center(child: errorIcon),
      );
    }

    return Container(
      width: width ?? double.infinity,
      height: height ?? double.infinity,
      decoration: BoxDecoration(
        color: WColors.slate500.withValues(alpha: 0.1),
        borderRadius: borderRadius,
      ),
      child: Center(child: errorIcon),
    );
  }
}
