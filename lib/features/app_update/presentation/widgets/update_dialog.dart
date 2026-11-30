import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/w_dialog_actions.dart';

abstract final class UpdateDialogKeys {
  static const card = Key('updateDialog.card');
  static const icon = Key('updateDialog.icon');
  static const title = Key('updateDialog.title');
  static const message = Key('updateDialog.message');
  static const primary = Key('updateDialog.primary');
  static const secondary = Key('updateDialog.secondary');
}

class UpdateDialogAction {
  const UpdateDialogAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

// Root overlay shared by the store force update and the code-push prompt; scrim taps never close it.
class UpdateDialog extends StatelessWidget {
  const UpdateDialog({
    super.key,
    required this.title,
    required this.message,
    this.primary,
    this.secondary,
    required this.blocking,
  });

  final String title;
  final String message;
  final UpdateDialogAction? primary;
  final UpdateDialogAction? secondary;

  // True blocks system back.
  final bool blocking;

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: 12.fw);

    return PopScope(
      canPop: !blocking,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: ColoredBox(
          color: const Color(0x1A000000),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(12.fw),
                child: Material(
                  key: UpdateDialogKeys.card,
                  color: WColors.white,
                  borderRadius: BorderRadius.circular(24.fr),
                  clipBehavior: Clip.antiAlias,
                  child: Semantics(
                    scopesRoute: true,
                    namesRoute: true,
                    explicitChildNodes: true,
                    label: title,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16.fw, 12.fw, 16.fw, 16.fw),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Only the copy scrolls, so the buttons keep their full height.
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const _UpdateIcon(key: UpdateDialogKeys.icon),
                                  gap,
                                  Text(
                                    title,
                                    key: UpdateDialogKeys.title,
                                    textAlign: TextAlign.center,
                                    style: WTextStyle.titleLg.semiBold.figma
                                        .copyWith(color: WColors.black),
                                  ),
                                  gap,
                                  SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      message,
                                      key: UpdateDialogKeys.message,
                                      style: WTextStyle.bodyLarge.figma
                                          .copyWith(color: WColors.black),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (primary != null || secondary != null) ...[
                            SizedBox(height: 24.fw),
                            _actions(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    final p = primary;
    final s = secondary;
    final primaryAction = p == null
        ? null
        : WDialogAction(
            key: UpdateDialogKeys.primary,
            label: p.label,
            onPressed: p.onPressed,
          );
    final secondaryAction = s == null
        ? null
        : WDialogAction(
            key: UpdateDialogKeys.secondary,
            label: s.label,
            onPressed: s.onPressed,
          );
    // Alone, the way out is the only button and takes the filled look.
    return WDialogActions(
      primary: (primaryAction ?? secondaryAction)!,
      secondary: primaryAction == null ? null : secondaryAction,
    );
  }
}

class _UpdateIcon extends StatelessWidget {
  const _UpdateIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128.fw,
      height: 128.fw,
      decoration: const BoxDecoration(
        color: WColors.slate100,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.system_update_alt_rounded,
        size: 56.fw,
        color: WColors.primary,
      ),
    );
  }
}
