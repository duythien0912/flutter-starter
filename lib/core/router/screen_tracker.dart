import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

typedef Screen = ({
  String name,
  String? feature,
  Map<String, Object?>? extraParams,
});

const Map<String, Screen> routeScreens = {
  'splash': (name: 'splash', feature: null, extraParams: null),
  'login': (name: 'login', feature: 'auth', extraParams: null),
  'otp-confirm': (name: 'otp-confirm', feature: 'auth', extraParams: null),
  'home': (name: 'home', feature: null, extraParams: null),
  'profile': (name: 'profile', feature: 'profile', extraParams: null),
  'notifications': (
    name: 'notification-list',
    feature: 'notification',
    extraParams: null,
  ),
  'webview': (name: 'webview', feature: null, extraParams: null),
};

const Screen errorScreen =
    (name: 'error-fallback', feature: null, extraParams: null);

Screen screenOf(String routeName, Uri uri) =>
    routeScreens[routeName] ??
    (name: routeName, feature: null, extraParams: null);

// Sheets and dialogs are not in the configuration, so the screen under them stays current.
({Screen screen, ValueKey<String> key})? topScreen(RouteMatchList config) {
  if (config.isError) {
    return (screen: errorScreen, key: ValueKey<String>('${config.uri}'));
  }
  if (config.isEmpty) return null;
  final RouteMatch leaf = config.last;
  // A pushed page carries its own match list, shell routes included.
  if (leaf is ImperativeRouteMatch) {
    final pushed = topScreen(leaf.matches);
    return pushed == null ? null : (screen: pushed.screen, key: leaf.pageKey);
  }
  return (
    screen: screenOf(leaf.route.name ?? leaf.matchedLocation, config.uri),
    key: leaf.pageKey,
  );
}

// Every page in the stack, also those pushed inside a shell route.
Iterable<ValueKey<String>> _pageKeys(List<RouteMatchBase> matches) sync* {
  for (final match in matches) {
    yield match.pageKey;
    if (match is ShellRouteMatch) yield* _pageKeys(match.matches);
    if (match is ImperativeRouteMatch) yield* _pageKeys(match.matches.matches);
  }
}

// Sends screen_view when a page opens and deeplink_open for the page an outside link lands on.
class ScreenTracker {
  ScreenTracker({required void Function(TrackEventParams) track})
      : _track = track;

  final void Function(TrackEventParams) _track;
  GoRouter? _router;
  Set<ValueKey<String>> _openPages = const {};
  ValueKey<String>? _topKey;
  String? _deeplinkUrl;
  bool _navigating = false;

  String? get currentScreen => _current?.name;
  Screen? _current;

  // Its listener must run ahead of the Router's, so attach before the router is built.
  void attach(GoRouter router) {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    _router?.routeInformationProvider.removeListener(_onNavigate);
    _router = router
      ..routeInformationProvider.addListener(_onNavigate)
      ..routerDelegate.addListener(_onRouteChanged);
  }

  void expectDeeplink(String url) => _deeplinkUrl = url;

  // Deeplink to a page that is already open: no page change follows, so report on the current screen.
  void trackDeeplinkOpen(String url) {
    final screen = _current;
    if (screen != null) _trackDeeplink(url, screen);
  }

  void _trackDeeplink(String url, Screen screen) => _track(TrackEventParams(
        eventName: AnalyticsEvents.deeplinkOpen,
        attributes: {
          AnalyticsParams.deeplinkUrl: url,
          AnalyticsParams.screenName: screen.name,
        },
      ));

  // Back pops the delegate without going through the provider. The parse
  // that follows a navigation is synchronous, so a microtask ends it.
  void _onNavigate() {
    _navigating = true;
    scheduleMicrotask(() => _navigating = false);
  }

  void _onRouteChanged() {
    final config = _router!.routerDelegate.currentConfiguration;
    final top = topScreen(config);
    if (top == null) return;
    // Back to a page already open is not a new view.
    final returning = !_navigating && _openPages.contains(top.key);
    // A refresh (refreshListenable, e.g. auth state) re-parses the same page.
    final sameTop = top.key == _topKey;
    _openPages = {..._pageKeys(config.matches), top.key};
    _topKey = top.key;
    _current = top.screen;

    final url = _deeplinkUrl;
    _deeplinkUrl = null;
    if (url != null) _trackDeeplink(url, top.screen);
    if (returning || (sameTop && url == null)) return;
    _track(TrackEventParams(
      eventName: AnalyticsEvents.screenView,
      attributes: {
        AnalyticsParams.screenName: top.screen.name,
        if (top.screen.feature != null)
          AnalyticsParams.featureId: top.screen.feature,
        if (top.screen.extraParams != null) ...top.screen.extraParams!,
      },
    ));
  }
}
