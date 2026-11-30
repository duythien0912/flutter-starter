import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/features/notification/domain/constants/notification_constants.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

abstract final class NotificationButtonKeys {
  static const button = 'notifications-button';
}

class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key});

  @override
  Widget build(BuildContext context) {
    final double iconSize = 22.fw;
    final double btnSize = iconSize + 16.fw;

    return Semantics(
      container: true,
      identifier: NotificationButtonKeys.button,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => context.push(AppRoutes.notifications),
          borderRadius: BorderRadius.circular(50),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: btnSize,
                height: btnSize,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: WColors.white,
                ),
                child: Center(
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.black,
                    size: iconSize,
                  ),
                ),
              ),
              BlocBuilder<NotificationCubit, NotificationState>(
                builder: (BuildContext context, NotificationState state) {
                  final int unreadCount = state.unreadCount;
                  if (unreadCount <= 0) {
                    return const SizedBox.shrink();
                  }

                  final String badgeText =
                      unreadCount > NotificationConstants.maxBadgeCount
                          ? '${NotificationConstants.maxBadgeCount}+'
                          : unreadCount.toString().padLeft(2, '0');

                  return Positioned(
                    right: -8.fw,
                    top: -4.fw,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 4.fw).copyWith(
                        bottom: 2.fw,
                        top: 1.fw,
                      ),
                      decoration: BoxDecoration(
                        color: WColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: WColors.white),
                      ),
                      child: Center(
                        child: Text(
                          badgeText,
                          style: WTextStyle.bodySmallWhite.copyWith(
                            fontSize: 10.fw,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
