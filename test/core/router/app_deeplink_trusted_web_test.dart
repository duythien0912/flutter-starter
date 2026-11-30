import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _trusted = {'example.com'};

GoRoute _route(String path, String name) => GoRoute(
      path: path,
      name: name,
      builder: (_, __) => Scaffold(body: Text(name)),
    );

Future<(GoRouter, AppDeeplinkHandler)> _pump(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => shell,
        branches: [
          StatefulShellBranch(routes: [_route('/home', 'home')]),
        ],
      ),
      _route(AppRoutes.webview, 'webview'),
    ],
  );
  final handler = AppDeeplinkHandler(trustedWebHosts: _trusted)
    ..attachRouter(router);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  await handler.onHomeInitialized();
  return (router, handler);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (_) async => true,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      null,
    );
  });

  group('Given the trusted host example.com,', () {
    test('when an https url on that exact host is checked, then it is trusted.',
        () {
      expect(
        AppDeeplinkHandler.isTrustedWebUrl(
            Uri.parse('https://example.com/page'), _trusted),
        isTrue,
      );
    });

    test('when an https url on a subdomain is checked, then it is trusted.',
        () {
      expect(
        AppDeeplinkHandler.isTrustedWebUrl(
            Uri.parse('https://shop.example.com/page'), _trusted),
        isTrue,
      );
    });

    test('when an http url on that host is checked, then it is not trusted.',
        () {
      expect(
        AppDeeplinkHandler.isTrustedWebUrl(
            Uri.parse('http://example.com/page'), _trusted),
        isFalse,
      );
    });

    test(
        'when an https url on the lookalike evilexample.com is checked, '
        'then it is not trusted.', () {
      expect(
        AppDeeplinkHandler.isTrustedWebUrl(
            Uri.parse('https://evilexample.com/page'), _trusted),
        isFalse,
      );
    });

    test('when an https url on another host is checked, then it is not trusted.',
        () {
      expect(
        AppDeeplinkHandler.isTrustedWebUrl(
            Uri.parse('https://other.org/page'), _trusted),
        isFalse,
      );
    });
  });

  group('Given an app link to the webview on an untrusted host,', () {
    testWidgets('when it is handled, then the webview is not pushed.',
        (tester) async {
      final (router, handler) = await _pump(tester);

      await handler.handleDeepLink(
        '${AppRoutes.webview}?url=${Uri.encodeComponent('https://evil.org/x')}',
        deeplinkUrl: AppRoutes.webview,
      );
      await tester.pumpAndSettle();

      expect(router.canPop(), isFalse);
    });
  });

  group('Given a push that links to the webview on an untrusted host,', () {
    testWidgets('when it is tapped, then the webview is not pushed.',
        (tester) async {
      final (router, handler) = await _pump(tester);

      await handler.handleNotificationDeepLink(
        'appstarter://webview?url=${Uri.encodeComponent('https://evil.org/x')}',
        extra: <String, dynamic>{'notification_id': '7'},
      );
      await tester.pumpAndSettle();

      expect(router.canPop(), isFalse);
    });
  });

  group('Given a push whose external link sits inside navigation,', () {
    testWidgets('when it is tapped, then that link opens in the browser.',
        (tester) async {
      final launched = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          if (call.method == 'launch') launched.add(call.arguments['url']);
          return true;
        },
      );
      final (_, handler) = await _pump(tester);

      await handler.handleNotificationDeepLink(
        'https://promo.example.com/x',
        extra: <String, dynamic>{
          'navigation': '{"external_link":"https://promo.example.com/x"}',
        },
      );
      await tester.pumpAndSettle();

      expect(launched, ['https://promo.example.com/x']);
    });
  });

  group('Given an app link to the webview on a trusted host,', () {
    testWidgets('when it is handled, then the webview is pushed.',
        (tester) async {
      final (_, handler) = await _pump(tester);

      await handler.handleDeepLink(
        '${AppRoutes.webview}?url=${Uri.encodeComponent('https://example.com/x')}',
        deeplinkUrl: AppRoutes.webview,
      );
      await tester.pumpAndSettle();

      expect(find.text('webview'), findsOneWidget);
    });
  });
}
