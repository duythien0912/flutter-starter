import 'dart:async';

import 'package:logger/logger.dart';
import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/services/firebase_messaging_service.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';

import '../../domain/constants/notification_constants.dart';
import '../../domain/entities/notification_message.dart';
import '../../domain/usecases/get_notification_inbox_messages_usecase.dart';
import '../../domain/usecases/get_notification_unread_count_usecase.dart';
import '../../domain/usecases/is_notification_permission_enabled_usecase.dart';
import '../../domain/usecases/mark_all_notifications_as_read_usecase.dart';
import '../../domain/usecases/mark_notification_as_read_usecase.dart';
import 'notification_state.dart';

class NotificationCubit extends SafeCubit<NotificationState> {
  NotificationCubit({
    required GetNotificationInboxMessagesUseCase
        getNotificationInboxMessagesUseCase,
    required GetNotificationUnreadCountUseCase
        getNotificationUnreadCountUseCase,
    required IsNotificationPermissionEnabledUseCase
        isNotificationPermissionEnabledUseCase,
    required MarkNotificationAsReadUseCase markNotificationAsReadUseCase,
    required MarkAllNotificationsAsReadUseCase
        markAllNotificationsAsReadUseCase,
    required AppEventBus eventBus,
    required Logger logger,
  })  : _getNotificationInboxMessagesUseCase =
            getNotificationInboxMessagesUseCase,
        _getNotificationUnreadCountUseCase = getNotificationUnreadCountUseCase,
        _isNotificationPermissionEnabledUseCase =
            isNotificationPermissionEnabledUseCase,
        _markNotificationAsReadUseCase = markNotificationAsReadUseCase,
        _markAllNotificationsAsReadUseCase = markAllNotificationsAsReadUseCase,
        _logger = logger,
        super(const NotificationInitial()) {
    _notificationReceivedSub =
        eventBus.on<NotificationReceivedEvent>().listen((_) {
      _enqueue(() => _onNotificationReceived());
    });
    _notificationTappedSub = eventBus
        .on<NotificationTappedEvent>()
        .listen((NotificationTappedEvent event) {
      _enqueue(() => _onNotificationTapped(event));
    });
    _foregroundRefreshSub =
        eventBus.on<AppForegroundRefreshRequestedEvent>().listen((_) {
      _enqueue(() => _onForegroundRefreshRequested());
    });
  }

  final GetNotificationInboxMessagesUseCase
      _getNotificationInboxMessagesUseCase;
  final GetNotificationUnreadCountUseCase _getNotificationUnreadCountUseCase;
  final IsNotificationPermissionEnabledUseCase
      _isNotificationPermissionEnabledUseCase;
  final MarkNotificationAsReadUseCase _markNotificationAsReadUseCase;
  final MarkAllNotificationsAsReadUseCase _markAllNotificationsAsReadUseCase;
  final Logger _logger;
  late final StreamSubscription<NotificationReceivedEvent>
      _notificationReceivedSub;
  late final StreamSubscription<NotificationTappedEvent> _notificationTappedSub;
  late final StreamSubscription<AppForegroundRefreshRequestedEvent>
      _foregroundRefreshSub;

  /// Bumped on logout: a result fetched for the previous session is dropped.
  int _session = 0;

  /// Bumped per inbox load: only the latest load may publish its result.
  int _loadSeq = 0;

  /// Serializes event handlers so they run one at a time, in arrival order.
  Future<void> _eventQueue = Future<void>.value();

  void _enqueue(Future<void> Function() task) {
    _eventQueue = _eventQueue.then((_) => task()).catchError(
      (Object error, StackTrace stackTrace) {
        _logger.e(
          '[NotificationCubit] Event handler failed.',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
  }

  Future<void> _onNotificationReceived() async {
    await refreshUnreadCount();
    if (state is NotificationLoaded) {
      await refresh();
    }
  }

  Future<void> _onNotificationTapped(NotificationTappedEvent event) async {
    final int? messageId =
        FirebaseMessagingService.extractMessageId(event.data);
    if (messageId == null) return;
    await markAsReadById(messageId);
  }

  Future<void> _onForegroundRefreshRequested() async {
    await refreshUnreadCount();
    if (state is NotificationLoaded) {
      await refresh();
    }
  }

  Future<void> refreshUnreadCount() async {
    final int session = _session;
    try {
      final int count = await _getNotificationUnreadCountUseCase();
      if (isClosed || session != _session) return;
      final NotificationState current = state;
      if (current is NotificationInitial) {
        safeEmit(NotificationInitial(unreadCount: count));
      } else if (current is NotificationLoading) {
        safeEmit(NotificationLoading(unreadCount: count));
      } else if (current is NotificationLoaded) {
        safeEmit(current.copyWith(unreadCount: count));
      } else if (current is NotificationError) {
        safeEmit(NotificationError(
          current.message,
          unreadCount: count,
          isNetworkError: current.isNetworkError,
        ));
      }
    } catch (error, stackTrace) {
      _logger.e(
        '[NotificationCubit] Failed to refresh unread count.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> loadNotifications({bool showLoading = true}) async {
    final int session = _session;
    final int load = ++_loadSeq;
    bool isStale() => session != _session || load != _loadSeq;

    if (showLoading) {
      safeEmit(NotificationLoading(unreadCount: state.unreadCount));
    }

    try {
      final List<NotificationMessage> notifications =
          await _getNotificationInboxMessagesUseCase(page: 1);
      final bool notificationEnabled =
          await _isNotificationPermissionEnabledUseCase();
      if (isStale()) return;

      safeEmit(
        NotificationLoaded(
          notifications: notifications,
          notificationEnabled: notificationEnabled,
          hasMore: notifications.length >= NotificationConstants.pageSize,
          currentPage: 1,
          unreadCount: state.unreadCount,
        ),
      );
    } catch (error, stackTrace) {
      _logger.e(
        '[NotificationCubit] Failed to load notifications.',
        error: error,
        stackTrace: stackTrace,
      );
      if (isStale()) return;
      safeEmit(
        NotificationError(
          error.toString(),
          unreadCount: state.unreadCount,
          isNetworkError: error is NetworkException,
        ),
      );
    }
  }

  Future<void> loadMore() async {
    final NotificationLoaded? current = _currentLoadedState();
    if (current == null || current.isLoadingMore || !current.hasMore) {
      return;
    }

    safeEmit(current.copyWith(isLoadingMore: true));
    final int session = _session;

    try {
      final int nextPage = current.currentPage + 1;
      final List<NotificationMessage> moreNotifications =
          await _getNotificationInboxMessagesUseCase(page: nextPage);

      // Re-read state after await — a concurrent refresh may have replaced it
      final NotificationLoaded? afterAwait = _currentLoadedState();
      if (session != _session ||
          afterAwait == null ||
          !afterAwait.isLoadingMore) {
        return;
      }

      // Deduplicate by ID to handle offset-based pagination shifts
      final Set<int> existingIds =
          afterAwait.notifications.map((NotificationMessage n) => n.id).toSet();
      final List<NotificationMessage> deduped = moreNotifications
          .where((NotificationMessage n) => !existingIds.contains(n.id))
          .toList();

      final List<NotificationMessage> merged = [
        ...afterAwait.notifications,
        ...deduped,
      ];

      safeEmit(
        afterAwait.copyWith(
          notifications: merged,
          isLoadingMore: false,
          hasMore: moreNotifications.length >= NotificationConstants.pageSize,
          currentPage: nextPage,
        ),
      );
    } catch (error, stackTrace) {
      _logger.e(
        '[NotificationCubit] Failed to load more notifications.',
        error: error,
        stackTrace: stackTrace,
      );
      final NotificationLoaded? latest = _currentLoadedState();
      if (latest != null) {
        safeEmit(latest.copyWith(isLoadingMore: false));
      }
    }
  }

  Future<void> refresh() async {
    await loadNotifications(showLoading: false);
  }

  Future<void> markAsRead(NotificationMessage notification) async {
    final NotificationLoaded? current = _currentLoadedState();
    if (current == null || notification.isRead) {
      return;
    }

    // Optimistic UI update: mark as read immediately
    final List<NotificationMessage> updated = current.notifications
        .map(
          (NotificationMessage item) => item.id == notification.id
              ? item.copyWith(status: MessageStatus.read)
              : item,
        )
        .toList();
    final int optimisticUnread =
        current.unreadCount > 0 ? current.unreadCount - 1 : 0;
    safeEmit(current.copyWith(
      notifications: updated,
      unreadCount: optimisticUnread,
    ));

    // Fire API call in background, revert on failure
    final bool result = await _markNotificationAsReadUseCase(notification.id);
    if (!result) {
      // Revert optimistic update using original status
      final NotificationLoaded? latest = _currentLoadedState();
      if (latest != null) {
        final List<NotificationMessage> reverted = latest.notifications
            .map(
              (NotificationMessage item) => item.id == notification.id
                  ? item.copyWith(status: notification.status)
                  : item,
            )
            .toList();
        safeEmit(latest.copyWith(
          notifications: reverted,
          unreadCount: current.unreadCount,
        ));
      }
      // Refresh from server to get accurate count
      unawaited(refreshUnreadCount());
      return;
    }

    // Refresh badge count from server to keep in sync
    unawaited(refreshUnreadCount());
  }

  /// Marks a notification read by id — used when the user taps a push
  /// notification (the inbox list may not be loaded yet). Reuses [markAsRead]
  /// for the optimistic path when the message is already loaded, otherwise
  /// hits the API directly and refreshes the badge count.
  Future<void> markAsReadById(int notificationId) async {
    if (notificationId <= 0) return;

    final NotificationLoaded? current = _currentLoadedState();
    if (current != null) {
      for (final NotificationMessage item in current.notifications) {
        if (item.id == notificationId) {
          await markAsRead(item);
          return;
        }
      }
    }

    final int session = _session;
    final bool result = await _markNotificationAsReadUseCase(notificationId);
    if (!result || session != _session) return;

    unawaited(refreshUnreadCount());
    if (state is NotificationLoaded) {
      unawaited(refresh());
    }
  }

  Future<bool> markAllAsRead() async {
    final NotificationLoaded? current = _currentLoadedState();
    if (current == null || current.isProcessing) {
      return false;
    }

    // Optimistic UI update: mark all as read immediately
    final List<NotificationMessage> updated = current.notifications
        .map((NotificationMessage item) =>
            item.copyWith(status: MessageStatus.read))
        .toList();
    safeEmit(current.copyWith(
      notifications: updated,
      unreadCount: 0,
      isProcessing: true,
    ));
    final int session = _session;

    // Fire API call in background, revert on failure
    final bool result = await _markAllNotificationsAsReadUseCase();

    if (!result) {
      // Undo the read marks on what is shown now, not the pre-call snapshot:
      // the user may have logged out or the list may have changed meanwhile.
      final NotificationLoaded? latest = _currentLoadedState();
      if (session == _session && latest != null) {
        final Map<int, MessageStatus> before = {
          for (final NotificationMessage n in current.notifications)
            n.id: n.status,
        };
        safeEmit(latest.copyWith(
          notifications: latest.notifications
              .map((NotificationMessage n) => before.containsKey(n.id)
                  ? n.copyWith(status: before[n.id])
                  : n)
              .toList(),
          unreadCount: current.unreadCount,
          isProcessing: false,
        ));
      }
      unawaited(refreshUnreadCount());
      return false;
    }

    final NotificationLoaded? latest = _currentLoadedState();
    if (latest != null) {
      safeEmit(latest.copyWith(isProcessing: false));
    }

    // Refresh badge count from server to keep in sync
    unawaited(refreshUnreadCount());

    return true;
  }

  NotificationLoaded? _currentLoadedState() {
    final NotificationState current = state;
    if (current is NotificationLoaded) {
      return current;
    }

    return null;
  }

  void clearForLogout() {
    _session++;
    safeEmit(const NotificationInitial());
  }

  @override
  Future<void> close() {
    _notificationReceivedSub.cancel();
    _notificationTappedSub.cancel();
    _foregroundRefreshSub.cancel();
    return super.close();
  }
}
