import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

class WEmptySection extends StatelessWidget {
  const WEmptySection({
    super.key,
    this.title,
    this.content,
    this.mascot,
    this.fullPage = false,
    this.showContent = true,
    this.action,
  });

  final String? title;
  final String? content;

  final bool fullPage;

  final bool showContent;

  final String? mascot;

  final Widget? action;

  static const String _mascot = 'assets/images/states/empty_state.svg';

  static Widget _image(String path, double size) => path.endsWith('.svg')
      ? SvgPicture.asset(path, width: size, height: size, fit: BoxFit.fill)
      : Image.asset(path, width: size, height: size, fit: BoxFit.fill);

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
            child: ColoredBox(
              color: WColors.orange05,
              child: _image(mascot ?? _mascot, size),
            ),
          ),
          SizedBox(height: 12.fw),
          SizedBox(
            width: double.infinity,
            child: Text(
              title ?? l10n.emptySectionTitle,
              textAlign: TextAlign.center,
              style: (fullPage ? WTextStyle.titleXl : WTextStyle.titleLg)
                  .semiBold
                  .figma
                  .copyWith(color: WColors.black),
            ),
          ),
          if (showContent) ...[
            SizedBox(height: 12.fw),
            SizedBox(
              width: double.infinity,
              child: Text(
                content ?? l10n.emptySectionContent,
                textAlign: TextAlign.center,
                style:
                    WTextStyle.bodyLarge.figma.copyWith(color: WColors.black),
              ),
            ),
          ],
          if (action case final action?) ...[
            SizedBox(height: 12.fw),
            action,
          ],
        ],
      ),
    );
  }
}
