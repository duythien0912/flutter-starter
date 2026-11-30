import 'package:flutter/material.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/shared/widgets/w_empty_section.dart';
import 'package:app_starter/shared/widgets/w_error_section.dart';

/// No messages: a full-page empty state, centred by the page.
class NotificationsEmptyState extends StatelessWidget {
  const NotificationsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return WEmptySection(
      fullPage: true,
      title: l10n.notificationsEmptyTitle,
      content: l10n.notificationsEmptyMessage,
    );
  }
}

/// The first load failed. Retry reloads; pull-to-refresh works too.
class NotificationsErrorState extends StatelessWidget {
  const NotificationsErrorState({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) =>
      WErrorSection(onRetry: onRetry, fullPage: true);
}

/// Shown above the list while the app's notification permission is off.
/// Enable opens the system notification settings.
class NotificationsPermissionRemindCard extends StatelessWidget {
  const NotificationsPermissionRemindCard({
    super.key,
    required this.onEnable,
  });

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: EdgeInsets.all(12.fw),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WColors.orange20, WColors.orange10],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.fr)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 28.fw,
                  color: WColors.primary,
                ),
                SizedBox(width: 12.fw),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.notificationsRemindTitle,
                        style: WTextStyle.titleLg.semiBold.figma
                            .copyWith(color: WColors.black),
                      ),
                      SizedBox(height: 4.fw),
                      Text(
                        l10n.notificationsRemindMessage,
                        style: WTextStyle.bodyLarge.figma
                            .copyWith(color: WColors.neutral50),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.fw),
          AccentPillButton(
            key: const Key('notificationsRemind.enable'),
            label: l10n.notificationsRemindEnable,
            variant: AccentPillVariant.filled,
            fullWidth: false,
            onPressed: onEnable,
          ),
        ],
      ),
    );
  }
}
