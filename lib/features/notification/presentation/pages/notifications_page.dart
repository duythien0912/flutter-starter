import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/track.dart';
import 'package:app_starter/features/notification/domain/constants/notification_constants.dart';
import 'package:app_starter/features/notification/domain/entities/notification_message.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/shared/widgets/w_appbar.dart';

import '../widgets/mark_all_read_button.dart';
import '../widgets/notification_card.dart';
import '../widgets/notification_list_states.dart';

abstract final class NotificationsPageKeys {
  static const list = Key('notifications.list');
}

/// The inbox: one column of [NotificationCard]s on the app-wide
/// [NotificationCubit], so marking messages read here updates the badge.
/// Loading is card skeletons, also for the next page (one card at the end).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<NotificationCubit>(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView>
    with WidgetsBindingObserver {
  static const String _featureId = 'notification';
  static const int _skeletonCount = 7;

  late final NotificationCubit _cubit = context.read<NotificationCubit>();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_cubit.refresh());
    });
    final initial = _cubit.state;
    if (initial is NotificationError) _onLoadFailed(initial);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_cubit.refresh());
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >=
        position.maxScrollExtent -
            NotificationConstants.loadMoreScrollThreshold) {
      _cubit.loadMore();
    }
  }

  Future<void> _enableNotifications() {
    return AppSettings.openAppSettings(type: AppSettingsType.notification);
  }

  String get _screenState => switch (_cubit.state) {
        NotificationError(:final isNetworkError) => isNetworkError
            ? AnalyticsScreenStates.noNetwork
            : AnalyticsScreenStates.serverError,
        NotificationLoaded(:final notifications) when notifications.isEmpty =>
          'empty',
        _ => 'success',
      };

  void _onLoadFailed(NotificationError state) {
    final Failure failure =
        state.isNetworkError ? const NetworkFailure() : const ServerFailure();
    trackScreenStateForFailure(failure, featureId: _featureId);
  }

  void _retry() {
    trackScreenRetry(
      AnalyticsRetryMethods.retryButton,
      screenState: _screenState,
      featureId: _featureId,
    );
    unawaited(_cubit.loadNotifications());
  }

  Future<void> _markAllAsRead() async {
    final state = _cubit.state;
    if (state is! NotificationLoaded) return;
    final l10n = AppLocalizations.of(context)!;

    // Nothing unread on screen: confirm with the server's count first, as
    // unread messages can sit past the first page.
    if (!state.notifications.any((n) => !n.isRead)) {
      await _cubit.refreshUnreadCount();
      if (!mounted) return;
      if (_cubit.state.unreadCount == 0) {
        ToastUtils.showInfo(l10n.notificationsMarkAllReadSuccess);
        return;
      }
    }

    final success = await _cubit.markAllAsRead();
    if (!mounted) return;
    ToastUtils.showInfo(
      success
          ? l10n.notificationsMarkAllReadSuccess
          : l10n.notificationsMarkAllReadFailed,
    );
  }

  /// A failed refresh lands in [NotificationError], so the list being
  /// loaded afterwards is the success signal.
  Future<void> _pullToRefresh() async {
    trackScreenRetry(
      AnalyticsRetryMethods.pullToRefresh,
      screenState: _screenState,
      featureId: _featureId,
    );
    final l10n = AppLocalizations.of(context)!;
    await _cubit.refresh();
    if (mounted && _cubit.state is NotificationLoaded) {
      ToastUtils.showSuccess(l10n.commonDataUpdated);
    }
  }

  Future<void> _openNotification(NotificationMessage notification) async {
    if (!notification.isRead) unawaited(_cubit.markAsRead(notification));

    // Deep link takes priority over external link.
    final deepLink = notification.deepLink;
    if (deepLink != null) {
      await getIt<AppDeeplinkHandler>().handleDeepLink(
        AppDeeplinkHandler.parseDeeplinkUri(deepLink) ?? '',
        extra: notification.metadata,
      );
      return;
    }

    final externalLink = notification.externalLink;
    if (externalLink != null) {
      final url = Uri.tryParse(externalLink);
      if (url != null && await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: WColors.orange10,
      appBar: WAppBar(
        title: l10n.notificationsTitle,
        actions: [MarkAllReadButton(onPressed: _markAllAsRead)],
      ),
      body: BlocListener<NotificationCubit, NotificationState>(
        listenWhen: (previous, current) =>
            current is NotificationError && previous is! NotificationError,
        listener: (_, state) => _onLoadFailed(state as NotificationError),
        child: BlocBuilder<NotificationCubit, NotificationState>(
          builder: (context, state) => switch (state) {
            NotificationLoaded() => _loaded(context, state),
            NotificationError() => _refreshable(
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: NotificationsErrorState(onRetry: _retry),
                  ),
                ),
              ),
            _ => _skeletons(),
          },
        ),
      ),
    );
  }

  Widget _loaded(BuildContext context, NotificationLoaded state) {
    final remind = state.notificationEnabled
        ? null
        : NotificationsPermissionRemindCard(onEnable: _enableNotifications);
    if (state.notifications.isEmpty) {
      return _refreshable(
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: NotificationsEmptyState()),
        ),
        banner: remind,
      );
    }

    final notifications = state.notifications;
    final itemCount = notifications.length + (state.isLoadingMore ? 1 : 0);
    return _refreshable(
      SliverList.separated(
        itemCount: itemCount,
        separatorBuilder: (_, __) => SizedBox(height: 8.fw),
        itemBuilder: (context, index) {
          if (index == notifications.length) {
            return const NotificationCardSkeleton();
          }
          final notification = notifications[index];
          return NotificationCard(
            key: ValueKey(notification.id),
            notification: notification,
            onTap: () => _openNotification(notification),
          );
        },
      ),
      banner: remind,
    );
  }

  Widget _skeletons() {
    return SafeArea(
      left: false,
      right: false,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: _listPadding,
        itemCount: _skeletonCount,
        separatorBuilder: (_, __) => SizedBox(height: 8.fw),
        itemBuilder: (_, __) => const NotificationCardSkeleton(),
      ),
    );
  }

  EdgeInsets get _listPadding => EdgeInsets.all(12.fw);

  /// One page-level sliver viewport inside the refresh indicator, with the
  /// bounce on every platform.
  Widget _refreshable(Widget content, {Widget? banner}) {
    return RefreshIndicator(
      onRefresh: _pullToRefresh,
      color: WColors.primary,
      child: CustomScrollView(
        key: NotificationsPageKeys.list,
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverSafeArea(
            left: false,
            right: false,
            top: false,
            sliver: SliverPadding(
              padding: _listPadding,
              sliver: banner == null
                  ? content
                  : SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(child: banner),
                        SliverToBoxAdapter(child: SizedBox(height: 8.fw)),
                        content,
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
