import 'package:flutter/material.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';

class WDialogAction {
  const WDialogAction({
    required this.label,
    required this.onPressed,
    this.variant,
    this.key,
  });

  final String label;
  final VoidCallback onPressed;

  final AccentPillVariant? variant;
  final Key? key;
}

class WDialogActions extends StatelessWidget {
  const WDialogActions({super.key, required this.primary, this.secondary});

  final WDialogAction primary;
  final WDialogAction? secondary;

  static double get _gap => 12.fw;

  static WDialogActions of<T>(
    List<T> items, {
    required bool Function(T) isPrimary,
    required WDialogAction Function(int index, T item) action,
  }) {
    final i = items.indexWhere(isPrimary);
    final p = i < 0 ? 0 : i;
    return WDialogActions(
      primary: action(p, items[p]),
      secondary: items.length < 2 ? null : action(1 - p, items[1 - p]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = this.secondary;
    final primaryButton =
        _button(primary, primary.variant ?? AccentPillVariant.filled);
    if (secondary == null) return primaryButton;
    final secondaryButton =
        _button(secondary, secondary.variant ?? AccentPillVariant.outline);

    return LayoutBuilder(
      builder: (context, constraints) {
        assert(constraints.hasBoundedWidth,
            'WDialogActions needs a bounded width');
        final fits = AccentPillButton.labelsFit(
          context,
          [primary.label, secondary.label],
          (constraints.maxWidth - _gap) / 2,
        );
        if (fits) {
          return Row(
            children: [
              Expanded(child: secondaryButton),
              SizedBox(width: _gap),
              Expanded(child: primaryButton),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [primaryButton, SizedBox(height: _gap), secondaryButton],
        );
      },
    );
  }

  static Widget _button(WDialogAction action, AccentPillVariant variant) =>
      AccentPillButton(
        key: action.key,
        label: action.label,
        variant: variant,
        onPressed: action.onPressed,
      );
}
