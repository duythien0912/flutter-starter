import 'dart:async';

import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/services/app_background_refresh_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeConnectivity extends Fake implements Connectivity {
  List<ConnectivityResult> current = [ConnectivityResult.wifi];
  final changes = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

void main() {
  late AppEventBus bus;
  late _FakeConnectivity connectivity;
  late List<AppEvent> events;
  late int unreadCount;

  AppBackgroundRefreshService build({bool withUnread = false}) =>
      AppBackgroundRefreshService(
        eventBus: bus,
        connectivity: connectivity,
        getUnreadCount: withUnread ? () async => unreadCount : null,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    bus = AppEventBus();
    connectivity = _FakeConnectivity();
    events = [];
    unreadCount = 0;
    bus.on<AppEvent>().listen(events.add);
  });

  group('Given no refresh has happened yet, when the app resumes online,', () {
    test('then a foreground refresh is requested', () async {
      await build().handleAppResumed();
      await pumpEventQueue();

      expect(events.single, isA<AppForegroundRefreshRequestedEvent>());
    });
  });

  group('Given a refresh just happened, when the app resumes again,', () {
    test('then no second refresh is requested within five minutes', () async {
      final service = build();
      await service.handleAppResumed();

      await service.handleAppResumed();
      await pumpEventQueue();

      expect(events, hasLength(1));
    });
  });

  group('Given the device is offline, when the app resumes,', () {
    test('then nothing is requested', () async {
      connectivity.current = [ConnectivityResult.none];

      await build().handleAppResumed();
      await pumpEventQueue();

      expect(events, isEmpty);
    });
  });

  group(
      'Given a recent refresh and an unread count of 1, when the count '
      'becomes 2 and the app resumes,', () {
    test('then a foreground refresh is requested', () async {
      SharedPreferences.setMockInitialValues({
        'last_foreground_refresh': DateTime.now().millisecondsSinceEpoch,
        'last_unread_count': 1,
      });
      unreadCount = 2;

      await build(withUnread: true).handleAppResumed();
      await pumpEventQueue();

      expect(events.single, isA<AppForegroundRefreshRequestedEvent>());
    });
  });

  group('Given monitoring started offline, when connectivity returns,', () {
    test('then ConnectivityRestoredEvent is fired', () async {
      connectivity.current = [ConnectivityResult.none];
      final service = build();
      await service.startMonitoring();

      connectivity.changes.add([ConnectivityResult.wifi]);
      await pumpEventQueue();
      service.dispose();

      expect(events.single, isA<ConnectivityRestoredEvent>());
    });
  });
}
