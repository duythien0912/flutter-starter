import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

GoRoute _route(String path, String name) => GoRoute(
      path: path,
      name: name,
      builder: (_, __) => Scaffold(body: Text(name)),
    );

Future<(GoRouter, AppDeeplinkHandler, List<TrackEventParams>)> _pump(
  WidgetTester tester, {
  String initialLocation = '/home',
  bool enterHome = true,
}) async {
  final events = <TrackEventParams>[];
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => shell,
        branches: [
          StatefulShellBranch(routes: [_route('/home', 'home')]),
          StatefulShellBranch(routes: [_route('/profile', 'profile')]),
        ],
      ),
      _route('/settings', 'settings'),
      _route('/notifications', 'notifications'),
      _route('/detail', 'detail'),
    ],
  );
  final tracker = ScreenTracker(track: events.add)..attach(router);
  final handler = AppDeeplinkHandler(screenTracker: tracker)
    ..attachRouter(router);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  if (enterHome) await handler.onHomeInitialized();
  return (router, handler, events);
}

List<Map<String, dynamic>?> _opens(List<TrackEventParams> events) => [
      for (final e in events)
        if (e.eventName == AnalyticsEvents.deeplinkOpen) e.attributes,
    ];

void main() {
  group('Given a link with a query and a fragment,', () {
    test('when its tracked url is built, then the query stays.', () {
      expect(
        AppDeeplinkHandler.trackedUrl('/detail?id=1&utm_source=zalo'),
        '/detail?id=1&utm_source=zalo',
      );
    });

    test('when its tracked url is built, then the fragment is dropped.', () {
      expect(AppDeeplinkHandler.trackedUrl('/profile#top'), '/profile');
    });
  });

  testWidgets('an outside link is pushed and reported once', (tester) async {
    final (router, handler, events) = await _pump(tester);
    const link = '/detail?id=1&utm_source=push';
    await handler.handleDeepLink(link, deeplinkUrl: link);
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/detail?id=1&utm_source=push',
        AnalyticsParams.screenName: 'detail',
      },
    ]);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(_opens(events), hasLength(1));
  });

  testWidgets('an in-app link navigates without deeplink_open', (tester) async {
    final (_, handler, events) = await _pump(tester);
    await handler.handleDeepLink('/detail?id=1');
    await tester.pumpAndSettle();

    expect(find.text('detail'), findsOneWidget);
    expect(_opens(events), isEmpty);
  });

  testWidgets('a tab link replaces the stack with that tab', (tester) async {
    final (router, handler, events) = await _pump(tester);
    router.push('/settings');
    await tester.pumpAndSettle();
    await handler.handleDeepLink('/profile', deeplinkUrl: '/profile');
    await tester.pumpAndSettle();

    expect(router.canPop(), isFalse);
    expect(_opens(events).single![AnalyticsParams.screenName], 'profile');
  });

  testWidgets('a bad link shows the error page over the current one',
      (tester) async {
    final (router, handler, events) = await _pump(tester);
    router.push('/settings');
    await tester.pumpAndSettle();
    await handler.handleDeepLink('/nope', deeplinkUrl: '/nope');
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/nope',
        AnalyticsParams.screenName: 'error-fallback',
      },
    ]);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('settings'), findsOneWidget);
  });

  testWidgets('a link to the open page is reported on that page',
      (tester) async {
    final (_, handler, events) = await _pump(tester);
    await handler.handleDeepLink('/home', deeplinkUrl: '/home?utm_source=x');
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/home?utm_source=x',
        AnalyticsParams.screenName: 'home',
      },
    ]);
  });

  testWidgets('a link held until home is reported when it opens',
      (tester) async {
    final (router, handler, events) =
        await _pump(tester, initialLocation: '/settings', enterHome: false);
    await handler.handleDeepLink('/profile', deeplinkUrl: '/profile');
    await tester.pumpAndSettle();
    expect(_opens(events), isEmpty);

    router.go('/home');
    await tester.pumpAndSettle();
    await handler.onHomeInitialized();
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/profile',
        AnalyticsParams.screenName: 'profile',
      },
    ]);
  });

  testWidgets('a push tap is reported once, on the screen it lands on',
      (tester) async {
    final (_, handler, events) = await _pump(tester);
    await handler.handleNotificationDeepLink('appstarter://detail?id=1');
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/detail?id=1',
        AnalyticsParams.screenName: 'detail',
      },
    ]);
  });

  testWidgets('a push to an unknown route is reported on the fallback list',
      (tester) async {
    final (_, handler, events) = await _pump(tester);
    await handler.handleNotificationDeepLink('appstarter://nope');
    await tester.pumpAndSettle();

    expect(_opens(events), [
      {
        AnalyticsParams.deeplinkUrl: '/nope',
        AnalyticsParams.screenName: 'notification-list',
      },
    ]);
  });

  group('Given a CMS deep link with the app scheme and a host,', () {
    test('when it is parsed, then it becomes that route with the query.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri(
            'appstarter://detail?id=1&data=abc'),
        '/detail?id=1&data=abc',
      );
    });
  });

  group('Given a CMS deep link with the app scheme and an empty host,', () {
    test('when it is parsed, then it becomes that route.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri('appstarter:///notifications'),
        '/notifications',
      );
    });
  });

  group('Given a CMS deep link that is a path with a leading slash,', () {
    test('when it is parsed, then it stays the same.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri('/notifications'),
        '/notifications',
      );
    });
  });

  group('Given a CMS deep link that is a path without a leading slash,', () {
    test('when it is parsed, then a leading slash is added.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri('notifications'),
        '/notifications',
      );
    });
  });

  group('Given a page that takes the links to itself,', () {
    test('when a link reaches it in any written form, then it gets the path.',
        () {
      final handler = AppDeeplinkHandler();
      final seen = <String>[];
      handler.addInPlaceHandler((uri) {
        seen.add(uri.toString());
        return true;
      });

      for (final link in [
        'appstarter://collections/C1?tab=profile',
        'https://example.com/collections/C1?tab=profile',
        '/collections/C1?tab=profile',
      ]) {
        expect(handler.openInPlace(link), isTrue);
      }
      expect(seen, List.filled(3, '/collections/C1?tab=profile'));
    });

    test('when two pages are open, then the latest is asked first.', () {
      final handler = AppDeeplinkHandler();
      final asked = <String>[];
      handler
        ..addInPlaceHandler((_) {
          asked.add('lower');
          return true;
        })
        ..addInPlaceHandler((_) {
          asked.add('upper');
          return false;
        });

      expect(handler.openInPlace('/collections/C1'), isTrue);
      expect(asked, ['upper', 'lower']);
    });

    test('when the page has gone, then it is not asked.', () {
      final handler = AppDeeplinkHandler();
      final remove = handler.addInPlaceHandler((_) => true);
      remove();

      expect(handler.openInPlace('/collections/C1'), isFalse);
    });

    testWidgets('when a push link is for it, then nothing is pushed.',
        (tester) async {
      final (router, handler, events) = await _pump(tester);
      final taken = <Uri>[];
      handler.addInPlaceHandler((uri) {
        taken.add(uri);
        return true;
      });
      const link = '/settings?utm_source=push';

      await handler.handleDeepLink(link, deeplinkUrl: link);
      await tester.pumpAndSettle();

      expect(taken.single.path, '/settings');
      expect(find.text('home'), findsOneWidget);
      expect(find.text('settings'), findsNothing);
      expect(_opens(events), hasLength(1));
    });
  });

  group('Given an unmatched deeplink from outside the app,', () {
    testWidgets('when it is opened, then deeplink_open reports error-fallback.',
        (tester) async {
      final (_, handler, events) = await _pump(tester);
      await handler.handleDeepLink('/does-not-exist',
          deeplinkUrl: '/does-not-exist');
      await tester.pumpAndSettle();

      expect(_opens(events), [
        {
          AnalyticsParams.deeplinkUrl: '/does-not-exist',
          AnalyticsParams.screenName: 'error-fallback',
        },
      ]);
    });
  });

  group('Given a link with the app scheme and nothing after it,', () {
    test('when it is parsed, then it names no page.', () {
      expect(AppDeeplinkHandler.parseDeeplinkUri('appstarter://'), isNull);
    });
  });

  group('Given a web link to the site root,', () {
    test('when it is parsed, then it names no page.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri('https://example.com/'),
        isNull,
      );
    });
  });

  group('Given a link that opened the app before the session was restored,',
      () {
    testWidgets(
        'when the session is restored and home loads, '
        'then the link opens.', (tester) async {
      final (router, handler, _) =
          await _pump(tester, initialLocation: '/detail', enterHome: false);
      await handler.handleDeepLink('/notifications');

      handler.onSessionChanged(signedIn: true);
      router.go('/home');
      await tester.pumpAndSettle();
      await handler.onHomeInitialized();
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), '/notifications');
    });
  });

  group('Given a signed-in user with a queued link,', () {
    testWidgets('when the user signs out, then the queued link is dropped.',
        (tester) async {
      final (_, handler, _) =
          await _pump(tester, initialLocation: '/detail', enterHome: false);
      handler.onSessionChanged(signedIn: true);
      await handler.handleDeepLink('/notifications');

      handler.onSessionChanged(signedIn: false);

      expect(handler.pendingDeeplink, isNull);
    });
  });

  group('Given a link with the app scheme and no slashes,', () {
    test('when it is parsed, then it gets a leading slash.', () {
      expect(
        AppDeeplinkHandler.parseDeeplinkUri('appstarter:notifications'),
        '/notifications',
      );
    });
  });
}
