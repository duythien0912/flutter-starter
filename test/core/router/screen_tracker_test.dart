import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

Widget _page(String label) => Scaffold(body: Text(label));

GoRoute _route(String path, String name) =>
    GoRoute(path: path, name: name, builder: (_, __) => _page(name));

GoRouter _router([Listenable? refresh]) => GoRouter(
      initialLocation: '/home',
      refreshListenable: refresh,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => shell,
          branches: [
            StatefulShellBranch(routes: [_route('/home', 'home')]),
            StatefulShellBranch(routes: [_route('/profile', 'profile')]),
          ],
        ),
        _route('/notifications', 'notifications'),
        _route('/login', 'login'),
        _route('/custom', 'custom-route'),
      ],
    );

Future<(GoRouter, ScreenTracker, List<TrackEventParams>)> _pump(
  WidgetTester tester, {
  Listenable? refresh,
}) async {
  final events = <TrackEventParams>[];
  final router = _router(refresh);
  final tracker = ScreenTracker(track: events.add)..attach(router);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return (router, tracker, events);
}

List<String> _views(List<TrackEventParams> events) => [
      for (final e in events)
        if (e.eventName == AnalyticsEvents.screenView)
          e.attributes![AnalyticsParams.screenName] as String,
    ];

void main() {
  group('Given the app opens on home, when a page is pushed,', () {
    testWidgets('then screen_view is sent for both with the feature id',
        (tester) async {
      final (router, _, events) = await _pump(tester);

      router.push('/notifications');
      await tester.pumpAndSettle();

      expect(_views(events), ['home', 'notification-list']);
      expect(events.first.attributes, {AnalyticsParams.screenName: 'home'});
      expect(
          events.last.attributes![AnalyticsParams.featureId], 'notification');
    });

    testWidgets('then a route missing from the map reports its route name',
        (tester) async {
      final (router, _, events) = await _pump(tester);

      router.push('/custom');
      await tester.pumpAndSettle();

      expect(_views(events), ['home', 'custom-route']);
    });
  });

  group('Given a page is pushed over home, when back is pressed,', () {
    testWidgets('then no screen_view is sent but the current screen follows',
        (tester) async {
      final (router, tracker, events) = await _pump(tester);
      router.push('/notifications');
      await tester.pumpAndSettle();

      router.pop();
      await tester.pumpAndSettle();

      expect(_views(events), ['home', 'notification-list']);
      expect(tracker.currentScreen, 'home');
    });
  });

  group('Given the app is on home, when the tab switches to profile and back,',
      () {
    testWidgets('then every tab switch sends screen_view', (tester) async {
      final (router, _, events) = await _pump(tester);

      router.go('/profile');
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pumpAndSettle();

      expect(_views(events), ['home', 'profile', 'home']);
    });
  });

  group('Given the router refreshes, when the page stays the same,', () {
    testWidgets('then no extra screen_view is sent', (tester) async {
      final refresh = ChangeNotifier();
      final (_, _, events) = await _pump(tester, refresh: refresh);

      refresh.notifyListeners();
      await tester.pumpAndSettle();

      expect(_views(events), ['home']);
    });
  });

  group('Given a page is pushed, when it is replaced by another,', () {
    testWidgets('then the new screen is reported and becomes current',
        (tester) async {
      final (router, tracker, events) = await _pump(tester);
      router.push('/notifications');
      await tester.pumpAndSettle();

      router.pushReplacement('/login');
      await tester.pumpAndSettle();

      expect(_views(events), ['home', 'notification-list', 'login']);
      expect(tracker.currentScreen, 'login');
    });
  });

  group('Given a bottom sheet is open on a page, when it closes,', () {
    testWidgets('then the page under it stays the current screen',
        (tester) async {
      final (router, tracker, events) = await _pump(tester);
      router.push('/notifications');
      await tester.pumpAndSettle();
      showModalBottomSheet<void>(
        context: tester.element(find.text('notifications')),
        builder: (_) => _page('sheet'),
      );
      await tester.pumpAndSettle();
      expect(tracker.currentScreen, 'notification-list');

      router.pop();
      await tester.pumpAndSettle();

      expect(tracker.currentScreen, 'notification-list');
      expect(_views(events), ['home', 'notification-list']);
    });
  });

  group('Given an unknown link, when it is opened,', () {
    testWidgets('then error-fallback shows on top and back returns home',
        (tester) async {
      final (router, tracker, events) = await _pump(tester);

      router.push('/nope');
      await tester.pumpAndSettle();
      expect(_views(events), ['home', 'error-fallback']);

      router.pop();
      await tester.pumpAndSettle();
      expect(tracker.currentScreen, 'home');
    });
  });

  group('Given a deeplink to login is expected, when it opens,', () {
    testWidgets('then deeplink_open names the screen it lands on, once',
        (tester) async {
      final (router, tracker, events) = await _pump(tester);

      tracker.expectDeeplink('/login');
      router.push('/login');
      await tester.pumpAndSettle();
      router.push('/notifications');
      await tester.pumpAndSettle();

      final opens = events
          .where((e) => e.eventName == AnalyticsEvents.deeplinkOpen)
          .map((e) => e.attributes);
      expect(opens, [
        {
          AnalyticsParams.deeplinkUrl: '/login',
          AnalyticsParams.screenName: 'login',
        },
      ]);
    });
  });
}
