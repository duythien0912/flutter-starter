import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/features/notification/data/datasources/mock_notification_datasource.dart';
import 'package:app_starter/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:app_starter/features/notification/domain/entities/notification_message.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_inbox_messages_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_unread_count_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/is_notification_permission_enabled_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_notification_as_read_usecase.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';

/// Holds the first inbox and unread-count reply until [release] runs; later
/// inbox calls answer at once with an empty list.
class _HeldDatasource extends MockNotificationDatasource {
  _HeldDatasource() : super(count: 25);

  final _gate = Completer<void>();
  var _inboxCalls = 0;

  void release() => _gate.complete();

  @override
  Future<List<NotificationMessage>> getInboxMessages({int page = 1}) async {
    if (++_inboxCalls > 1) return const [];
    await _gate.future;
    return super.getInboxMessages(page: page);
  }

  @override
  Future<int> getUnreadCount() async {
    await _gate.future;
    return super.getUnreadCount();
  }
}

/// Holds the mark-all-read reply until [fail] runs, then reports failure.
class _HeldMarkAllDatasource extends MockNotificationDatasource {
  _HeldMarkAllDatasource() : super(count: 25);

  final _gate = Completer<void>();

  void fail() => _gate.complete();

  @override
  Future<bool> markAllAsRead() async {
    await _gate.future;
    return false;
  }
}

NotificationCubit _build({MockNotificationDatasource? datasource}) {
  final repository = NotificationRepositoryImpl(
    datasource: datasource ?? MockNotificationDatasource(count: 25),
  );
  return NotificationCubit(
    getNotificationInboxMessagesUseCase:
        GetNotificationInboxMessagesUseCase(repository),
    getNotificationUnreadCountUseCase:
        GetNotificationUnreadCountUseCase(repository),
    isNotificationPermissionEnabledUseCase:
        IsNotificationPermissionEnabledUseCase(repository),
    markNotificationAsReadUseCase: MarkNotificationAsReadUseCase(repository),
    markAllNotificationsAsReadUseCase:
        MarkAllNotificationsAsReadUseCase(repository),
    eventBus: AppEventBus(),
    logger: Logger(level: Level.off),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late NotificationCubit cubit;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app_badge_plus'),
      (_) async => null,
    );
    cubit = _build();
  });
  tearDown(() => cubit.close());

  group('Given 25 inbox messages with 3 unread, when the inbox loads,', () {
    setUp(() async {
      await cubit.refreshUnreadCount();
      await cubit.loadNotifications();
    });

    test('then the first page of 20 shows with more to come.', () {
      final state = cubit.state as NotificationLoaded;
      expect(state.notifications, hasLength(20));
      expect(state.hasMore, isTrue);
    });

    test('then the unread count stays 3.', () {
      expect(cubit.state.unreadCount, 3);
    });
  });

  group('Given the first page is loaded, when more is requested,', () {
    setUp(() async {
      await cubit.loadNotifications();
      await cubit.loadMore();
    });

    test('then all 25 messages show and nothing more remains.', () {
      final state = cubit.state as NotificationLoaded;
      expect(state.notifications, hasLength(25));
      expect(state.hasMore, isFalse);
    });
  });

  group('Given 3 unread messages, when all are marked read,', () {
    setUp(() async {
      await cubit.refreshUnreadCount();
      await cubit.loadNotifications();
      await cubit.markAllAsRead();
    });

    test('then the unread count drops to 0.', () {
      expect(cubit.state.unreadCount, 0);
    });

    test('then no listed message is unread.', () {
      final state = cubit.state as NotificationLoaded;
      expect(state.notifications.where((m) => !m.isRead), isEmpty);
    });
  });

  group('Given a loaded inbox, when the user logs out,', () {
    setUp(() async {
      await cubit.loadNotifications();
      cubit.clearForLogout();
    });

    test('then the state resets to initial.', () {
      expect(cubit.state, isA<NotificationInitial>());
    });
  });

  group('Given an inbox load is in flight, when the user logs out,', () {
    late NotificationCubit heldCubit;

    setUp(() async {
      final datasource = _HeldDatasource();
      heldCubit = _build(datasource: datasource);
      final load = heldCubit.loadNotifications();
      final count = heldCubit.refreshUnreadCount();
      heldCubit.clearForLogout();
      datasource.release();
      await Future.wait([load, count]);
    });
    tearDown(() => heldCubit.close());

    test('then the previous user\'s inbox and badge are not shown.', () {
      expect(heldCubit.state, isA<NotificationInitial>());
      expect(heldCubit.state.unreadCount, 0);
    });
  });

  group(
      'Given mark-all-read is in flight, when the user logs out and the call '
      'then fails,', () {
    late NotificationCubit heldCubit;

    setUp(() async {
      final datasource = _HeldMarkAllDatasource();
      heldCubit = _build(datasource: datasource);
      await heldCubit.loadNotifications();
      final markAll = heldCubit.markAllAsRead();
      heldCubit.clearForLogout();
      datasource.fail();
      await markAll;
    });
    tearDown(() => heldCubit.close());

    test('then the previous user\'s inbox is not shown again.', () {
      expect(heldCubit.state, isA<NotificationInitial>());
    });
  });

  group(
      'Given mark-all-read is in flight, when the badge count refreshes and '
      'the call then fails,', () {
    late NotificationCubit heldCubit;

    setUp(() async {
      final datasource = _HeldMarkAllDatasource();
      heldCubit = _build(datasource: datasource);
      await heldCubit.refreshUnreadCount();
      await heldCubit.loadNotifications();
      final markAll = heldCubit.markAllAsRead();
      await heldCubit.refreshUnreadCount();
      datasource.fail();
      await markAll;
      await pumpEventQueue();
    });
    tearDown(() => heldCubit.close());

    test('then the unread messages show as unread again.', () {
      final state = heldCubit.state as NotificationLoaded;
      expect(state.notifications.where((m) => !m.isRead), hasLength(3));
    });
  });

  group('Given a slow inbox load, when a newer load finishes first,', () {
    late NotificationCubit heldCubit;

    setUp(() async {
      final datasource = _HeldDatasource();
      heldCubit = _build(datasource: datasource);
      final slow = heldCubit.loadNotifications();
      await heldCubit.loadNotifications();
      datasource.release();
      await slow;
    });
    tearDown(() => heldCubit.close());

    test('then the newer result stays.', () {
      final state = heldCubit.state as NotificationLoaded;
      expect(state.notifications, isEmpty);
    });
  });
}
