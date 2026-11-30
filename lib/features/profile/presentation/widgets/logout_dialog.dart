import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/track.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/w_dialog_actions.dart';

abstract final class LogoutDialogKeys {
  static const card = Key('logoutDialog.card');
  static const mascot = Key('logoutDialog.mascot');
  static const confirmButton = Key('logoutDialog.confirm');
  static const backButton = Key('logoutDialog.back');
}

/// Asks before logging out. Resolves true only on the confirm button; Back,
/// a barrier tap or system back resolve false.
Future<bool> showLogoutDialog(BuildContext context) async {
  trackEvent(AnalyticsEvents.dialogView, {
    AnalyticsParams.dialogName: 'sign-out',
  });
  // Not the root navigator: the app wraps the router in another one, out of
  // the router's reach, so Android back would pop the page under it.
  final routerNavigator =
      GoRouter.maybeOf(context)?.routerDelegate.navigatorKey.currentContext;
  final confirmed = await showDialog<bool>(
    context: routerNavigator ?? context,
    useRootNavigator: routerNavigator == null,
    // Black at 10% over an 8px backdrop blur (a Flutter sigma is half of it).
    barrierColor: const Color(0x1A000000),
    builder: (_) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      child: const LogoutDialog(),
    ),
  );
  if (confirmed == true) trackEvent(AnalyticsEvents.logout);
  return confirmed ?? false;
}

class LogoutDialog extends StatelessWidget {
  const LogoutDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final gap = SizedBox(height: 12.fw);

    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.fw),
          child: Material(
            key: LogoutDialogKeys.card,
            color: WColors.white,
            borderRadius: BorderRadius.circular(24.fr),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: l10n.logoutDialogTitle,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.fw, 12.fw, 16.fw, 16.fw),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Mascot(key: LogoutDialogKeys.mascot),
                    gap,
                    Text(
                      l10n.logoutDialogTitle,
                      textAlign: TextAlign.center,
                      style: WTextStyle.titleLg.semiBold.figma
                          .copyWith(color: WColors.black),
                    ),
                    gap,
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        l10n.logoutDialogMessage,
                        style: WTextStyle.bodyLarge.figma
                            .copyWith(color: WColors.black),
                      ),
                    ),
                    gap,
                    WDialogActions(
                      primary: WDialogAction(
                        key: LogoutDialogKeys.backButton,
                        label: l10n.commonBack,
                        onPressed: () => Navigator.of(context).pop(false),
                      ),
                      secondary: WDialogAction(
                        key: LogoutDialogKeys.confirmButton,
                        label: l10n.profileLogout,
                        onPressed: () => Navigator.of(context).pop(true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Mascot extends StatelessWidget {
  const _Mascot({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: ColoredBox(
        color: WColors.orange05,
        child: SvgPicture.asset(
          'assets/images/states/empty_state.svg',
          width: 128.fw,
          height: 128.fw,
          fit: BoxFit.fill,
        ),
      ),
    );
  }
}
