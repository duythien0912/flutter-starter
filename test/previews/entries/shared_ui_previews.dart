import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/shared/widgets/connectivity_banner.dart';
import 'package:app_starter/shared/widgets/error_page.dart';
import 'package:app_starter/shared/widgets/w_appbar.dart';
import 'package:app_starter/shared/widgets/w_cached_image.dart';
import 'package:app_starter/shared/widgets/w_dialog.dart';
import 'package:app_starter/shared/widgets/w_empty_section.dart';
import 'package:app_starter/shared/widgets/w_error_section.dart';
import 'package:app_starter/shared/widgets/w_sheet.dart';
import 'package:app_starter/shared/widgets/w_shimmer.dart';
import 'package:app_starter/shared/widgets/w_state_card.dart';
import 'package:app_starter/shared/widgets/wbutton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../preview_entry.dart';
import '../preview_widgets.dart';

AppLocalizations _l10n(BuildContext context) => AppLocalizations.of(context)!;

void _noop() {}

/// Previews for everything in `lib/shared/widgets`.
final List<PreviewEntry> sharedUiPreviews = [
  PreviewEntry(
    'Buttons',
    (context) {
      final l10n = _l10n(context);
      return PreviewColumn(
        items: [
          (
            'WButton: default, loading, disabled',
            Column(
              children: [
                WButton(
                    onPressed: _noop,
                    text: l10n.demoButtonPrimary,
                    isFullWidth: true),
                const SizedBox(height: 8),
                WButton(
                    onPressed: _noop,
                    text: l10n.demoButtonPrimary,
                    isFullWidth: true,
                    isLoading: true),
                const SizedBox(height: 8),
                WButton(
                    onPressed: null,
                    text: l10n.demoButtonPrimary,
                    isFullWidth: true),
              ],
            ),
          ),
          (
            'WButtonOutlined and WButtonText',
            Column(
              children: [
                WButtonOutlined(
                    onPressed: _noop,
                    text: l10n.demoButtonOutline,
                    isFullWidth: true),
                const SizedBox(height: 8),
                WButtonText(onPressed: _noop, text: l10n.commonClose),
              ],
            ),
          ),
          (
            'AccentPillButton: filled, outline, busy',
            Column(
              children: [
                AccentPillButton(
                  label: l10n.retry,
                  variant: AccentPillVariant.filled,
                  onPressed: _noop,
                ),
                const SizedBox(height: 8),
                AccentPillButton(
                  label: l10n.commonClose,
                  variant: AccentPillVariant.outline,
                  onPressed: _noop,
                ),
                const SizedBox(height: 8),
                AccentPillButton(
                  label: l10n.retry,
                  variant: AccentPillVariant.filled,
                  onPressed: _noop,
                  busy: true,
                ),
              ],
            ),
          ),
          (
            'WIconButton',
            const Row(
              children: [
                WIconButton(
                    onPressed: _noop, icon: Icon(Icons.chevron_left, size: 20)),
              ],
            ),
          ),
        ],
      );
    },
    frameHeight: 720,
  ),
  PreviewEntry(
    'App bar',
    (context) => Scaffold(
      backgroundColor: WColors.backgroundSurface,
      appBar: WAppBar(title: _l10n(context).profileTitle),
      body: const SizedBox.shrink(),
    ),
    scaffold: false,
    frameHeight: 120,
  ),
  PreviewEntry(
    'Dialog',
    (context) {
      final l10n = _l10n(context);
      return Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: WColors.black.withValues(alpha: 0.1)),
          ),
          Center(
            child: WDialog(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.demoDialogTitle,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(l10n.demoDialogBody),
                ],
              ),
              buttons: [
                DialogButton(title: l10n.demoDialogCancel),
                DialogButton(title: l10n.demoDialogConfirm, isPrimary: true),
              ],
            ),
          ),
        ],
      );
    },
    frameHeight: 360,
  ),
  PreviewEntry(
    'Bottom sheet',
    (context) {
      final l10n = _l10n(context);
      return Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: WColors.black.withValues(alpha: 0.1)),
          ),
          WSheet(
            title: l10n.demoSheetTitle,
            child: Text(l10n.demoSheetBody),
          ),
        ],
      );
    },
    frameHeight: 360,
  ),
  PreviewEntry(
    'Empty state',
    (context) => PreviewColumn(
      items: [
        ('Section', const WEmptySection()),
        ('Full page', const WEmptySection(fullPage: true)),
      ],
      spacing: 4,
    ),
    frameHeight: 640,
  ),
  PreviewEntry(
    'Error state',
    (context) => PreviewColumn(
      items: [
        ('Section with retry', WErrorSection(onRetry: _noop)),
        ('Full page, no retry', const WErrorSection(fullPage: true)),
      ],
      spacing: 4,
    ),
    frameHeight: 640,
  ),
  PreviewEntry(
    'Error page',
    (context) => const WErrorPage(),
    scaffold: false,
  ),
  PreviewEntry(
    'State card',
    (context) => Padding(
      padding: const EdgeInsets.all(20),
      child: WStateCard(child: WEmptySection(showContent: false)),
    ),
    frameHeight: 300,
  ),
  PreviewEntry(
    'Shimmer and image placeholders',
    (context) => PreviewColumn(
      items: [
        (
          'WShimmer: block and circle',
          Row(
            children: [
              WShimmer(
                  width: 160,
                  height: 80,
                  borderRadius: BorderRadius.circular(12)),
              const SizedBox(width: 12),
              WShimmer.circle(size: 80),
            ],
          ),
        ),
        (
          'WImage with no URL: broken-image fallback',
          Row(
            children: [
              WImage(
                imageUrl: '',
                width: 160,
                height: 80,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(width: 12),
              const WImage(imageUrl: '', width: 80, height: 80, isCircle: true),
            ],
          ),
        ),
      ],
    ),
    frameHeight: 320,
  ),
  PreviewEntry(
    'Connectivity banner offline',
    (context) => ConnectivityBanner(
      child: Center(child: Text(_l10n(context).emptySectionTitle)),
    ),
    prepare: _fakeOfflineConnectivity,
    frameHeight: 160,
  ),
];

/// Answers the connectivity_plus channels as if the device had no network.
void _fakeOfflineConnectivity(WidgetTester tester) {
  const methodChannel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  const eventChannel =
      MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  final messenger = tester.binding.defaultBinaryMessenger;

  messenger.setMockMethodCallHandler(methodChannel, (call) async {
    return ['none'];
  });
  messenger.setMockMethodCallHandler(eventChannel, (call) async => null);

  addTearDown(() {
    messenger.setMockMethodCallHandler(methodChannel, null);
    messenger.setMockMethodCallHandler(eventChannel, null);
  });
}
