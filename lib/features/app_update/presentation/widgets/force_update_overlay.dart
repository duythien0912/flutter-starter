import 'package:flutter/material.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/track.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_starter/features/app_update/presentation/widgets/update_dialog.dart';

class ForceUpdateOverlay extends StatefulWidget {
  final String storeUrl;

  const ForceUpdateOverlay({
    super.key,
    required this.storeUrl,
  });

  @override
  State<ForceUpdateOverlay> createState() => _ForceUpdateOverlayState();
}

class _ForceUpdateOverlayState extends State<ForceUpdateOverlay> {
  @override
  void initState() {
    super.initState();
    trackEvent(AnalyticsEvents.appUpdateView, {
      AnalyticsParams.isForced: true,
    });
  }

  void _onUpdate() {
    trackEvent(AnalyticsEvents.appUpdateClick, {
      AnalyticsParams.isForced: true,
    });
    _openStoreUrl(widget.storeUrl);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return UpdateDialog(
      title: l10n.forceUpdateTitle,
      message: l10n.forceUpdateMessage,
      primary: UpdateDialogAction(
        label: l10n.forceUpdateButton,
        onPressed: _onUpdate,
      ),
      blocking: true,
    );
  }

  Future<void> _openStoreUrl(String url) async {
    if (url.isEmpty) return;
    if (!url.startsWith('https://')) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
