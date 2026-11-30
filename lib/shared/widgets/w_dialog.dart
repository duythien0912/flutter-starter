import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/shared/widgets/w_dialog_actions.dart';

class DialogButton {
  final String title;
  final bool isPrimary;
  final VoidCallback? onTap;
  final dynamic result;

  const DialogButton({
    required this.title,
    this.isPrimary = false,
    this.onTap,
    this.result,
  });
}

enum DialogButtonLayout {
  horizontal,
  vertical,
}

class WDialog extends StatelessWidget {
  final Widget content;
  final List<DialogButton> buttons;
  final DialogButtonLayout buttonLayout;
  final double? buttonWidth;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final double? maxWidth;

  const WDialog({
    super.key,
    required this.content,
    required this.buttons,
    this.buttonLayout = DialogButtonLayout.horizontal,
    this.buttonWidth,
    this.borderRadius = 16,
    this.contentPadding,
    this.maxWidth = 320,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget content,
    required List<DialogButton> buttons,
    DialogButtonLayout buttonLayout = DialogButtonLayout.horizontal,
    double? buttonWidth,
    double borderRadius = 16,
    EdgeInsetsGeometry? contentPadding,
    double? maxWidth = 320,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.transparent,
      builder: (context) => WDialog(
        content: content,
        buttons: buttons,
        buttonLayout: buttonLayout,
        buttonWidth: buttonWidth,
        borderRadius: borderRadius,
        contentPadding: contentPadding,
        maxWidth: maxWidth,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          constraints:
              maxWidth != null ? BoxConstraints(maxWidth: maxWidth!) : null,
          decoration: BoxDecoration(
            color: WColors.white,
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding:
                    contentPadding ?? const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: content,
              ),
              if (buttons.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: _buildButtons(context),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    if (buttons.length > 2) {
      return buttonLayout == DialogButtonLayout.horizontal
          ? _buildHorizontalButtons()
          : _buildVerticalButtons();
    }
    return WDialogActions.of(
      buttons,
      isPrimary: (b) => b.isPrimary,
      action: (_, button) => WDialogAction(
        label: button.title,
        variant: button.isPrimary
            ? AccentPillVariant.filled
            : AccentPillVariant.outline,
        onPressed: () => _tap(context, button),
      ),
    );
  }

  static void _tap(BuildContext context, DialogButton button) {
    Navigator.of(context).pop(button.result);
    button.onTap?.call();
  }

  Widget _buildHorizontalButtons() {
    return Builder(
      builder: (context) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: buttons.asMap().entries.map((entry) {
            final index = entry.key;
            final button = entry.value;
            return Row(
              children: [
                if (index > 0) const SizedBox(width: 12),
                _buildButton(context, button, isFullWidth: false),
              ],
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildVerticalButtons() {
    return Builder(
      builder: (context) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: buttons.asMap().entries.map((entry) {
            final index = entry.key;
            final button = entry.value;
            return Column(
              children: [
                if (index > 0) const SizedBox(height: 12),
                _buildButton(context, button, isFullWidth: true),
              ],
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildButton(BuildContext context, DialogButton button,
      {required bool isFullWidth}) {
    final bgColor = button.isPrimary ? WColors.orange20 : WColors.slate100;
    final textColor = button.isPrimary ? WColors.primary : WColors.textPrimary;

    Widget buttonWidget = ElevatedButton(
      onPressed: () => _tap(context, button),
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: textColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        minimumSize: isFullWidth ? const Size(double.infinity, 48) : null,
      ),
      child: Text(
        button.title,
        style: WTextStyle.bodyMedium
            .copyWith(
              color: textColor,
            )
            .medium,
      ),
    );

    if (!isFullWidth && buttonWidth != null) {
      return SizedBox(
        width: buttonWidth,
        child: buttonWidget,
      );
    }

    return buttonWidget;
  }
}
