import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:app_starter/core/router/app_router.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';

class ToastUtils {
  static void showSuccess(
    String message, {
    Duration duration = const Duration(seconds: 3),
    bool playHaptic = false,
    ToastGravity? gravity,
    double? edgeSpacing,
    Color? backgroundColor,
  }) {
    _showToast(
      message,
      backgroundColor: backgroundColor ?? WColors.green600,
      duration: duration,
      gravity: gravity,
      edgeSpacing: edgeSpacing,
    );
    if (playHaptic) HapticFeedback.lightImpact();
  }

  static void showError(
    String message, {
    Duration duration = const Duration(seconds: 3),
    bool playHaptic = false,
    ToastGravity? gravity,
    double? edgeSpacing,
  }) {
    _showToast(
      message,
      backgroundColor: WColors.red600,
      duration: duration,
      gravity: gravity,
      edgeSpacing: edgeSpacing,
    );
    if (playHaptic) HapticFeedback.heavyImpact();
  }

  static void showInfo(
    String message, {
    Duration duration = const Duration(seconds: 3),
    bool playHaptic = false,
    ToastGravity? gravity,
    double? edgeSpacing,
  }) {
    _showToast(
      message,
      backgroundColor: WColors.slate600,
      duration: duration,
      gravity: gravity,
      edgeSpacing: edgeSpacing,
    );
    if (playHaptic) HapticFeedback.lightImpact();
  }

  static void dismissAll() {
    FToast().removeQueuedCustomToasts();
  }

  static void showWarning(
    String message, {
    Duration duration = const Duration(seconds: 3),
    bool playHaptic = false,
    ToastGravity? gravity,
    double? edgeSpacing,
  }) {
    _showToast(
      message,
      backgroundColor: WColors.yellow600,
      duration: duration,
      gravity: gravity,
      edgeSpacing: edgeSpacing,
    );
    if (playHaptic) HapticFeedback.mediumImpact();
  }

  static void _showToast(
    String message, {
    required Color backgroundColor,
    required Duration duration,
    ToastGravity? gravity,
    double? edgeSpacing,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    final effectiveGravity = gravity ?? ToastGravity.BOTTOM;
    final isTopOrBottom = effectiveGravity == ToastGravity.TOP ||
        effectiveGravity == ToastGravity.BOTTOM;

    final positionedToastBuilder = isTopOrBottom
        ? (BuildContext toastContext, Widget child, ToastGravity? _) {
            final mediaQuery = MediaQuery.of(toastContext);
            final safeArea = mediaQuery.padding;
            if (effectiveGravity == ToastGravity.TOP) {
              return Positioned(
                top: edgeSpacing != null ? edgeSpacing + safeArea.top : 100.0,
                left: 24.0,
                right: 24.0,
                child: child,
              );
            }
            return Positioned(
              bottom:
                  (edgeSpacing != null ? edgeSpacing + safeArea.bottom : 50.0) +
                      mediaQuery.viewInsets.bottom,
              left: 24.0,
              right: 24.0,
              child: child,
            );
          }
        : null;

    FToast().init(context).showToast(
          gravity: isTopOrBottom && effectiveGravity == ToastGravity.BOTTOM
              ? ToastGravity.NONE
              : effectiveGravity,
          toastDuration: duration,
          positionedToastBuilder: positionedToastBuilder,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              message,
              style: WTextStyle.bodyMediumWhite,
              textAlign: TextAlign.center,
            ),
          ),
        );
  }
}
