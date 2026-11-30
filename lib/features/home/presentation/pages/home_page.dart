import 'dart:async';

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/features/notification/presentation/widgets/notification_button.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/shared/widgets/w_dialog.dart';
import 'package:app_starter/shared/widgets/w_empty_section.dart';
import 'package:app_starter/shared/widgets/w_error_section.dart';
import 'package:app_starter/shared/widgets/w_sheet.dart';
import 'package:app_starter/shared/widgets/w_shimmer.dart';
import 'package:app_starter/shared/widgets/w_state_card.dart';
import 'package:app_starter/shared/widgets/wbutton.dart';

abstract final class HomePageKeys {
  static const root = 'home-page';
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      unawaited(getIt<AppDeeplinkHandler>().onHomeInitialized());
      try {
        unawaited(getIt<NotificationCubit>().refreshUnreadCount());
        final granted =
            await getIt<NotificationRepository>().requestPermission();
        if (granted && await SettingsCubit.isNotificationOptedIn()) {
          await getIt<NotificationRepository>().syncUserToken(
            trigger: AnalyticsNotificationTriggers.appOpen,
          );
        }
      } catch (e) {
        getIt<Logger>().w('Push permission or token sync failed: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);

    return Semantics(
      container: true,
      identifier: HomePageKeys.root,
      child: ColoredBox(
        color: WColors.orange10,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16.fw,
            padding.top + 16.fw,
            16.fw,
            padding.bottom + 120.fw,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.homeTitle,
                    style: WTextStyle.headingLarge.figma,
                  ),
                ),
                const NotificationButton(),
              ],
            ),
            SizedBox(height: 24.fw),
            _Section(
              title: l10n.demoSectionButtons,
              children: [
                WButton(
                  onPressed: () {},
                  text: l10n.demoButtonPrimary,
                  isFullWidth: true,
                ),
                AccentPillButton(
                  label: l10n.demoButtonOutline,
                  variant: AccentPillVariant.outline,
                  onPressed: () {},
                ),
              ],
            ),
            _Section(
              title: l10n.demoSectionOverlays,
              children: [
                WButton(
                  onPressed: () => _showDialog(context, l10n),
                  text: l10n.demoShowDialog,
                  isFullWidth: true,
                ),
                WButton(
                  onPressed: () => _showSheet(context, l10n),
                  text: l10n.demoShowSheet,
                  isFullWidth: true,
                ),
                WButton(
                  onPressed: () => ToastUtils.showInfo(l10n.demoToastMessage),
                  text: l10n.demoShowToast,
                  isFullWidth: true,
                ),
              ],
            ),
            _Section(
              title: l10n.demoSectionStates,
              children: [
                const WStateCard(child: WEmptySection()),
                WStateCard(child: WErrorSection(onRetry: () {})),
              ],
            ),
            _Section(
              title: l10n.demoSectionShimmer,
              children: [
                WShimmer(
                  height: 56.fw,
                  borderRadius: BorderRadius.circular(16.fr),
                ),
                WShimmer(
                  height: 56.fw,
                  borderRadius: BorderRadius.circular(16.fr),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _showDialog(BuildContext context, AppLocalizations l10n) {
    return WDialog.show<void>(
      context: context,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.demoDialogTitle, style: WTextStyle.titleLg.figma),
          SizedBox(height: 8.fw),
          Text(
            l10n.demoDialogBody,
            textAlign: TextAlign.center,
            style: WTextStyle.bodyLarge.figma,
          ),
        ],
      ),
      buttons: [
        DialogButton(title: l10n.demoDialogCancel),
        DialogButton(title: l10n.demoDialogConfirm, isPrimary: true),
      ],
    );
  }

  static Future<void> _showSheet(BuildContext context, AppLocalizations l10n) {
    return showWSheet<void>(
      context: context,
      title: l10n.demoSheetTitle,
      child: Text(l10n.demoSheetBody, style: WTextStyle.bodyLarge.figma),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 24.fw),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WTextStyle.titleLg.figma),
          SizedBox(height: 12.fw),
          for (final child in children) ...[
            child,
            SizedBox(height: 12.fw),
          ],
        ],
      ),
    );
  }
}
