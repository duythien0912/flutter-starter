import 'package:flutter/material.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

abstract final class MarkAllReadKeys {
  static const button = 'notifications-mark-all-read';
}

/// The top bar's trailing action: marks every message read in one tap.
class MarkAllReadButton extends StatelessWidget {
  const MarkAllReadButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.only(right: 8.fw),
      child: Semantics(
        identifier: MarkAllReadKeys.button,
        button: true,
        child: Material(
          color: WColors.white,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: 40.fixed,
              padding: EdgeInsets.symmetric(horizontal: 16.fw),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.notificationsMarkAllRead,
                    style: WTextStyle.bodyLarge.semiBold.figma
                        .copyWith(color: WColors.primary),
                  ),
                  SizedBox(width: 8.fw),
                  Icon(Icons.done_all_rounded,
                      size: 24.fw, color: WColors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
