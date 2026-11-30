import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:app_starter/shared/styles/color.dart';

class WButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String? text;
  final Widget? leading;
  final Widget? trailing;
  final bool isFullWidth;
  final bool isLoading;
  final Color? backgroundColor;
  final Color? disabledBackgroundColor;
  final Color? textColor;
  final double? height;
  final double borderRadius;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;
  final BorderSide? borderSide;

  const WButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.leading,
    this.trailing,
    this.isFullWidth = false,
    this.isLoading = false,
    this.backgroundColor,
    this.disabledBackgroundColor,
    this.textColor,
    this.height,
    this.borderRadius = 16,
    this.textStyle,
    this.padding,
    this.borderSide,
  });

  @override
  Widget build(BuildContext context) {
    final btnBackgroundColor = backgroundColor ?? WColors.primary;
    final btnTextColor = textColor ?? textStyle?.color ?? Colors.white;
    final effectiveHeight = height ?? 50;

    Widget button = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: btnBackgroundColor,
        foregroundColor: btnTextColor,
        disabledBackgroundColor: disabledBackgroundColor ??
            btnBackgroundColor.withValues(alpha: 0.6),
        elevation: 0,
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
        minimumSize: Size(isFullWidth ? double.infinity : 0, 0),
        fixedSize: Size.fromHeight(effectiveHeight),
        tapTargetSize: effectiveHeight < 48
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        side: borderSide,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: isLoading
          ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(btnTextColor),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) leading!,
                if (leading != null) SizedBox(width: 4),
                Text(
                  text ?? '',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: btnTextColor,
                  ).merge(textStyle).copyWith(
                        color: btnTextColor,
                      ),
                ),
                if (trailing != null) SizedBox(width: 4),
                if (trailing != null) trailing!,
              ],
            ),
    );

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }

    if (!isFullWidth) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          button,
        ],
      );
    }

    return button;
  }
}

class WButtonOutlined extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;
  final bool isFullWidth;
  final Color? borderColor;
  final Color? textColor;
  final double? height;
  final double borderRadius;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;

  const WButtonOutlined({
    super.key,
    required this.onPressed,
    required this.text,
    this.isFullWidth = false,
    this.borderColor,
    this.textColor,
    this.height,
    this.borderRadius = 12,
    this.textStyle,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final btnBorderColor = borderColor ?? WColors.primary;
    final btnTextColor = textColor ?? WColors.primary;
    final effectiveHeight = height ?? 50;

    Widget button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: btnTextColor,
        side: BorderSide(color: btnBorderColor, width: 1.5),
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
        minimumSize: Size(isFullWidth ? double.infinity : 0, 0),
        fixedSize: Size.fromHeight(effectiveHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16.sp,
          fontWeight: FontWeight.w600,
          color: btnTextColor,
        ).merge(textStyle),
      ),
    );

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }

    if (!isFullWidth) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          button,
        ],
      );
    }

    return button;
  }
}

class WButtonText extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;
  final Color? textColor;
  final double fontSize;
  final double? height;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;

  const WButtonText({
    super.key,
    required this.onPressed,
    required this.text,
    this.textColor,
    this.fontSize = 14,
    this.height,
    this.textStyle,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final btnTextColor = textColor ?? WColors.primary;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: btnTextColor,
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        minimumSize: Size(0, 0),
        fixedSize: height != null ? Size.fromHeight(height!) : null,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize.sp,
          fontWeight: FontWeight.w500,
          color: btnTextColor,
        ).merge(textStyle),
      ),
    );
  }
}

class WIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget icon;
  final double size;
  final Color? backgroundColor;
  final double borderRadius;

  const WIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.size = 32,
    this.backgroundColor,
    this.borderRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor ?? WColors.slate100,
          borderRadius: BorderRadius.circular(
              borderRadius != 0 ? borderRadius : size / 2),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(
              borderRadius != 0 ? borderRadius : size / 2),
          child: Center(
            child: icon,
          ),
        ),
      ),
    );
  }
}
