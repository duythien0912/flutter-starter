import 'package:flutter/material.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/text_style.dart';

import 'package:app_starter/shared/styles/figma_scale.dart';

enum AccentPillVariant {
  outline,

  filled,
}

class AccentPillButton extends StatelessWidget {
  const AccentPillButton({
    super.key,
    required this.label,
    required this.variant,
    required this.onPressed,
    this.busy = false,
    this.fullWidth = true,
    this.trailing,
    this.height = 56,
    this.horizontalPadding = _defaultHorizontalPadding,
  });

  static const double _defaultHorizontalPadding = 24;

  static TextStyle get _labelStyle => WTextStyle.bodyLarge.semiBold.figma;

  static bool labelsFit(
    BuildContext context,
    Iterable<String> labels,
    double width,
  ) {
    final room = width - 2 * _defaultHorizontalPadding.fw;
    var style = Theme.of(context).textTheme.bodyMedium!.merge(_labelStyle);
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final fits = painter.width <= room;
      painter.dispose();
      if (!fits) return false;
    }
    return true;
  }

  final String label;
  final AccentPillVariant variant;
  final VoidCallback onPressed;
  final bool busy;
  final bool fullWidth;

  final Widget? trailing;

  final double height;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final filled = variant == AccentPillVariant.filled;
    final ink = filled ? WColors.white : WColors.primary;

    return Semantics(
      button: true,
      child: Material(
        type: filled ? MaterialType.canvas : MaterialType.transparency,
        color: filled ? WColors.primary : null,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: WColors.primary, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: Container(
            width: fullWidth ? double.infinity : null,
            height: height.fixed,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding.fw),
            alignment: fullWidth ? Alignment.center : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy) ...[
                  SizedBox.square(
                    dimension: 18.fw,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(ink),
                    ),
                  ),
                  SizedBox(width: 8.fw),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _labelStyle.copyWith(color: ink),
                  ),
                ),
                if (trailing != null) ...[
                  SizedBox(width: 8.fw),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
