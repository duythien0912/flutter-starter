import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

class WErrorSection extends StatelessWidget {
  const WErrorSection({
    super.key,
    this.onRetry,
    this.title,
    this.content,
    this.fullPage = false,
  });

  final VoidCallback? onRetry;
  final String? title;
  final String? content;

  final bool fullPage;

  static const String _mascot = 'assets/images/states/error_state.svg';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = 128.fw;

    return Padding(
      padding: EdgeInsets.all(12.fw),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: SvgPicture.asset(
              _mascot,
              width: size,
              height: size,
              fit: BoxFit.fill,
            ),
          ),
          SizedBox(height: 12.fw),
          SizedBox(
            width: double.infinity,
            child: Text(
              title ?? l10n.errorSectionTitle,
              textAlign: TextAlign.center,
              style: (fullPage ? WTextStyle.titleXl : WTextStyle.titleLg)
                  .semiBold
                  .figma
                  .copyWith(color: WColors.black),
            ),
          ),
          SizedBox(height: 12.fw),
          SizedBox(
            width: double.infinity,
            child: Text(
              content ?? l10n.errorSectionContent,
              textAlign: TextAlign.center,
              style: WTextStyle.bodyLarge.figma.copyWith(color: WColors.black),
            ),
          ),
          if (onRetry case final onRetry?) ...[
            SizedBox(height: 12.fw),
            WRetryButton(
                key: const Key('errorSection.retry'), onPressed: onRetry),
          ],
        ],
      ),
    );
  }
}

class WRetryButton extends StatelessWidget {
  const WRetryButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  static const String _refresh = 'assets/icons/refresh.svg';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168.fw,
      child: AccentPillButton(
        label: AppLocalizations.of(context)!.retry,
        variant: AccentPillVariant.filled,
        onPressed: onPressed,
        trailing: SvgPicture.asset(_refresh, width: 24.fw, height: 24.fw),
      ),
    );
  }
}
