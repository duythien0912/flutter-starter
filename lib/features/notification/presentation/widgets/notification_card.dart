import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:app_starter/features/notification/domain/entities/notification_message.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/widgets/w_cached_image.dart';
import 'package:app_starter/shared/widgets/w_shimmer.dart';

abstract final class NotificationCardKeys {
  static const item = 'notification-item';
  static const unread = 'notification-unread';
}

/// One message in the inbox list.
///
/// Read changes four things: the background, the unread dot, the body colour
/// and the image opacity. The title keeps its colour.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
    this.maxLines,
  });

  final NotificationMessage notification;
  final VoidCallback onTap;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final seen = notification.isRead;
    final imageUrl = notification.imageUrl;
    final size = 40.fw;
    final avatar = SizedBox.square(
      dimension: size,
      child: imageUrl != null && imageUrl.isNotEmpty
          ? WImage(
              imageUrl: imageUrl,
              width: size,
              height: size,
              isCircle: true,
              placeholder: WShimmer.circle(size: size),
              errorWidget: _fallbackAvatar(size),
            )
          : _fallbackAvatar(size),
    );

    return Semantics(
      container: true,
      identifier: NotificationCardKeys.item,
      button: true,
      child: Material(
        color: seen ? WColors.orange05 : WColors.white,
        borderRadius: BorderRadius.circular(16.fr),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.all(12.fw),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(opacity: seen ? .5 : 1, child: avatar),
                    SizedBox(width: 8.fw),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            // Keeps a long title 8 clear of the unread dot.
                            padding: EdgeInsets.only(right: seen ? 0 : 12.fw),
                            child: _line(
                              notification.title,
                              WTextStyle.bodyLarge.semiBold.figma
                                  .copyWith(color: WColors.black),
                            ),
                          ),
                          SizedBox(height: 4.fw),
                          _line(
                            notification.message,
                            WTextStyle.bodyLarge.figma.copyWith(
                              color: seen ? WColors.neutral50 : WColors.black,
                            ),
                          ),
                          SizedBox(height: 4.fw),
                          _line(
                            _relativeTime(context, notification.createdAt),
                            WTextStyle.caption.figma
                                .copyWith(color: WColors.neutral50),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!seen)
                Positioned(
                  top: 8.fw,
                  right: 8.fw,
                  child: Semantics(
                    container: true,
                    identifier: NotificationCardKeys.unread,
                    child: Container(
                      width: 8.fw,
                      height: 8.fw,
                      decoration: const BoxDecoration(
                        color: WColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String text, TextStyle style) => Text(
        text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: style,
      );

  static Widget _fallbackAvatar(double size) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: WColors.orange20,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.notifications_none_rounded,
          color: WColors.primary,
          size: size / 2,
        ),
      );

  static String _relativeTime(BuildContext context, DateTime? at) {
    if (at == null) return '';
    final l10n = AppLocalizations.of(context)!;
    final local = at.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 1) return l10n.timeJustNow;
    if (diff.inHours < 1) return l10n.timeMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.timeHoursAgo(diff.inHours);
    if (diff.inDays == 1) return l10n.timeYesterday;
    if (diff.inDays < 7) return l10n.timeDaysAgo(diff.inDays);
    return DateFormat('dd/MM/yyyy').format(local);
  }
}

/// The card's own shape on white: a 40 disc and three bars.
class NotificationCardSkeleton extends StatelessWidget {
  const NotificationCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    // Shapes are an opaque mask: Shimmer paints its gradient through the
    // child's alpha, so a translucent shape would come out fainter.
    const mask = WColors.black;
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widthFactor,
          child: Container(
            height: height.fw,
            decoration: BoxDecoration(
              color: mask,
              borderRadius: BorderRadius.circular(8.fr),
            ),
          ),
        );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.fw),
      decoration: BoxDecoration(
        color: WColors.white,
        borderRadius: BorderRadius.circular(16.fr),
      ),
      child: Shimmer.fromColors(
        baseColor: WColors.black.withValues(alpha: .2),
        highlightColor: WColors.black.withValues(alpha: .1),
        period: const Duration(milliseconds: 1400),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40.fw,
              height: 40.fw,
              decoration: const BoxDecoration(
                color: mask,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 8.fw),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(.62, 24),
                  SizedBox(height: 4.fw),
                  bar(1, 24),
                  SizedBox(height: 4.fw),
                  bar(.34, 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
