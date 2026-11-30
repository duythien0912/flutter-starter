import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/core/services/firebase_messaging_service.dart';
import 'package:app_starter/core/services/sentry_config.dart';

class AppDeeplinkHandler {
  AppDeeplinkHandler({
    ScreenTracker? screenTracker,
    Set<String> trustedWebHosts = const {},
  })  : _screenTracker = screenTracker,
        _trustedWebHosts = trustedWebHosts;

  static const String scheme = 'appstarter';

  final ScreenTracker? _screenTracker;

  /// Hosts an outside link may open in the in-app WebView; others open in the browser.
  final Set<String> _trustedWebHosts;
  GoRouter? _router;
  bool _hasEnteredHome = false;
  String? _pendingDeeplink;
  Object? _pendingExtra;
  String? _pendingDeeplinkUrl;

  @visibleForTesting
  String? get pendingDeeplink => _pendingDeeplink;

  @visibleForTesting
  bool get hasEnteredHome => _hasEnteredHome;

  void attachRouter(GoRouter router) {
    _router = router;
  }

  /// Pages that show a link to themselves in place rather than a second copy
  /// on top. The latest registered, the page highest on the stack, is asked first.
  final List<bool Function(Uri location)> _inPlaceHandlers = [];

  /// Lets an open page take the links to itself; call the returned function
  /// when the page goes.
  VoidCallback addInPlaceHandler(bool Function(Uri location) handler) {
    _inPlaceHandlers.add(handler);
    return () => _inPlaceHandlers.remove(handler);
  }

  /// Hands [location] — any form [parseDeeplinkUri] reads — to an open page
  /// that shows it itself; true when one did.
  bool openInPlace(String location) {
    final String? path = parseDeeplinkUri(location);
    final Uri? uri = path == null ? null : Uri.tryParse(path);
    if (uri == null) return false;
    for (final handler in _inPlaceHandlers.reversed.toList()) {
      if (handler(uri)) return true;
    }
    return false;
  }

  /// Parses a raw deeplink URI into a GoRouter-compatible path.
  ///
  /// Supports:
  /// - `appstarter://settings?tab=1` → `/settings?tab=1`
  /// - `appstarter:///notifications` → `/notifications`
  /// - `/notifications` → `/notifications` (passthrough)
  /// - `notifications` → `/notifications` (auto-prefix)
  ///
  /// Returns null for a link with no page path (`appstarter://`, a site root).
  static String? parseDeeplinkUri(String? rawUri) {
    if (rawUri == null || rawUri.trim().isEmpty) return null;

    final String trimmed = rawUri.trim();
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final String path;
    if (uri.scheme == scheme) {
      path = uri.host.isNotEmpty
          ? '/${uri.host}${uri.path}'
          : uri.path.startsWith('/') || uri.path.isEmpty
              ? uri.path
              : '/${uri.path}';
    } else if (uri.scheme.isEmpty ||
        uri.scheme == 'https' ||
        uri.scheme == 'http') {
      path = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
    } else {
      return null;
    }

    // A bare `appstarter://` or site root names no page (`/` is the splash).
    if (path.isEmpty || path == '/') return null;
    final String query = uri.query.isNotEmpty ? '?${uri.query}' : '';
    return '$path$query';
  }

  /// Checks whether a given path matches any registered route, including
  /// parameterized ones like `/brands/:slug`.
  bool hasRoute(String path) {
    final GoRouter? router = _router;
    if (router == null) return false;
    return _routeExists(router, path);
  }

  static bool _routeExists(GoRouter router, String location) {
    final Uri? uri = Uri.tryParse(location);
    if (uri == null) return false;
    return !router.configuration.findMatch(uri).isError;
  }

  /// Handles deeplinks from remote notification clicks.
  ///
  /// Resolves the CTA action to an in-app route. If the route does not exist,
  /// falls back to [AppRoutes.notifications].
  Future<void> handleNotificationDeepLink(String? path, {Object? extra}) async {
    final String? parsed = parseDeeplinkUri(path);

    if (parsed == null || parsed.isEmpty) {
      _log('ℹ️ Notification deeplink empty or unparseable, '
          'falling back to /notifications');
      await handleDeepLink(AppRoutes.notifications, extra: extra);
      await _launchExternalLink(extra);
      return;
    }

    if (hasRoute(parsed)) {
      await handleDeepLink(parsed, extra: extra, deeplinkUrl: parsed);
    } else {
      _log('ℹ️ Route not found for "$parsed", '
          'falling back to /notifications');
      await handleDeepLink(
        AppRoutes.notifications,
        extra: extra,
        deeplinkUrl: parsed,
      );
      await _launchExternalLink(extra);
    }
  }

  Future<void> _launchExternalLink(Object? extra) async {
    if (extra is! Map) return;
    final String? link = FirebaseMessagingService.externalLinkFromData(
      extra.map((key, value) => MapEntry(key.toString(), value)),
    );
    if (link == null) return;
    final url = Uri.tryParse(link);
    if (url != null && url.hasScheme && await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Opens [path]. [deeplinkUrl] is set for a link that came from outside the
  /// app (an app link or a push tap) and makes the page it lands on send
  /// `deeplink_open`; in-app links leave it null.
  Future<void> handleDeepLink(
    String path, {
    Object? extra,
    String? deeplinkUrl,
  }) async {
    if (path.isEmpty) {
      _log('⚠️ Deeplink is empty');
      return;
    }

    _log('🧭 Navigating to: $path');

    try {
      final GoRouter? router = _router;
      if (router == null) {
        _log('⚠️ Router unavailable. Save pendingDeeplink: $path');
        _pendingDeeplink = path;
        _pendingExtra = extra;
        _pendingDeeplinkUrl = deeplinkUrl;
        return;
      }

      // Before the same-location check: a page keeps its first location
      // while it switches its own tabs.
      if (openInPlace(path)) {
        _log('ℹ️ Opened in place: $path');
        if (deeplinkUrl != null) {
          _screenTracker?.trackDeeplinkOpen(trackedUrl(deeplinkUrl));
        }
        return;
      }

      final String currentLocation = _currentLocation(router);
      if (_isSameLocation(path, currentLocation)) {
        _log('ℹ️ Skip duplicated deeplink route: $path');
        if (deeplinkUrl != null) {
          _screenTracker?.trackDeeplinkOpen(trackedUrl(deeplinkUrl));
        }
        return;
      }

      if (!_hasEnteredHome && !_isOnHomeRoute(router)) {
        _pendingDeeplink = path;
        _pendingExtra = extra;
        _pendingDeeplinkUrl = deeplinkUrl;
        _log(
          'ℹ️ Saved pendingDeeplink until home. currentLocation=$currentLocation, target=$path',
        );
        return;
      }

      if (_isOnHomeRoute(router)) {
        _hasEnteredHome = true;
      }

      _openRoute(router, path, extra: extra, deeplinkUrl: deeplinkUrl);
    } catch (e, stackTrace) {
      _log('❌ Navigation error: $e');
      SentryConfig.captureException(
        e,
        stackTrace: stackTrace,
        hint: 'Navigation failed for path: $path',
      );
    }
  }

  Future<void> onHomeInitialized() async {
    final GoRouter? router = _router;
    if (router == null || !_isOnHomeRoute(router)) {
      return;
    }

    _hasEnteredHome = true;
    final String? pendingPath = _pendingDeeplink;
    final Object? pendingExtra = _pendingExtra;
    final String? pendingUrl = _pendingDeeplinkUrl;
    if (!_canOpenPendingPath(router, pendingPath)) {
      _clearPending();
      return;
    }

    _log('🧭 Opening queued deeplink from home: $pendingPath');
    try {
      _openRoute(router, pendingPath!,
          extra: pendingExtra, deeplinkUrl: pendingUrl);
      _clearPending();
    } catch (e, stackTrace) {
      _pendingDeeplink = pendingPath;
      _pendingExtra = pendingExtra;
      _pendingDeeplinkUrl = pendingUrl;
      _log('❌ Failed to open queued deeplink: $e');
      SentryConfig.captureException(
        e,
        stackTrace: stackTrace,
        hint: 'Queued navigation failed for path: $pendingPath',
      );
    }
  }

  bool _signedIn = false;

  /// Feed every settled session state (signed in or signed out, never loading).
  /// Only a real sign-out drops the queued link, so a link that opened the app
  /// survives startup and the login that may follow it.
  void onSessionChanged({required bool signedIn}) {
    if (_signedIn && !signedIn) onUserLoggedOut();
    _signedIn = signedIn;
  }

  void onUserLoggedOut() {
    _hasEnteredHome = false;
    _clearPending();
  }

  void _clearPending() {
    _pendingDeeplink = null;
    _pendingExtra = null;
    _pendingDeeplinkUrl = null;
  }

  String _currentLocation(GoRouter router) {
    try {
      return router.state.uri.toString();
    } catch (_) {
      return router.routeInformationProvider.value.uri.toString();
    }
  }

  bool _canOpenPendingPath(GoRouter router, String? pendingPath) {
    if (pendingPath == null || _isSameLocation(pendingPath, AppRoutes.home)) {
      return false;
    }

    return !_isSameLocation(_currentLocation(router), pendingPath);
  }

  bool _isOnHomeRoute(GoRouter router) {
    final Uri? currentUri = Uri.tryParse(_currentLocation(router));
    return currentUri?.path == AppRoutes.home;
  }

  void _openRoute(
    GoRouter router,
    String location, {
    Object? extra,
    String? deeplinkUrl,
  }) {
    final Uri? target = Uri.tryParse(location);
    // A link from outside (app link, push) carries a deeplinkUrl; its extra is
    // the push payload, which the webview route reads `url` from too.
    if (target?.path == AppRoutes.webview &&
        (extra == null || deeplinkUrl != null)) {
      final Object? extraUrl = extra is Map ? extra['url'] : null;
      final Uri? page = Uri.tryParse(
          extraUrl?.toString() ?? target!.queryParameters['url'] ?? '');
      if (page == null || !isTrustedWebUrl(page, _trustedWebHosts)) {
        // An outside link must not show any page inside the app's chrome.
        _log('⚠️ Untrusted webview url, opening in browser: $page');
        if (page != null && (page.scheme == 'https' || page.scheme == 'http')) {
          unawaited(launchUrl(page, mode: LaunchMode.externalApplication));
        }
        return;
      }
    }

    if (deeplinkUrl != null) {
      _screenTracker?.expectDeeplink(trackedUrl(deeplinkUrl));
    }

    if (AppRoutes.isShellRootLocation(location)) {
      router.go(location, extra: extra);
      return;
    }

    if (!_routeExists(router, location)) {
      _log('⚠️ No route matches deeplink: $location');
    }
    // An unknown link is pushed too: go_router shows its error page on top.
    router.push(location, extra: extra);
  }

  /// https on one of [trustedHosts] or a subdomain of one.
  @visibleForTesting
  static bool isTrustedWebUrl(Uri url, Set<String> trustedHosts) {
    if (url.scheme != 'https' || url.host.isEmpty) return false;
    final host = url.host.toLowerCase();
    return trustedHosts.any((trusted) {
      final t = trusted.toLowerCase();
      return host == t || host.endsWith('.$t');
    });
  }

  /// [location] as reported in `deeplink_url`: path and query as given.
  @visibleForTesting
  static String trackedUrl(String location) {
    final Uri? uri = Uri.tryParse(location);
    if (uri == null) return location.split(RegExp('[?#]')).first;
    return uri.query.isEmpty
        ? uri.path
        : Uri(path: uri.path, queryParameters: uri.queryParametersAll)
            .toString();
  }

  bool _isSameLocation(String firstLocation, String secondLocation) {
    final Uri? firstUri = Uri.tryParse(firstLocation);
    final Uri? secondUri = Uri.tryParse(secondLocation);
    if (firstUri == null || secondUri == null) {
      return firstLocation == secondLocation;
    }

    if (firstUri.scheme != secondUri.scheme ||
        firstUri.host != secondUri.host ||
        firstUri.port != secondUri.port ||
        firstUri.path != secondUri.path) {
      return false;
    }

    return _sameQuery(
        firstUri.queryParametersAll, secondUri.queryParametersAll);
  }

  static bool _sameQuery(
    Map<String, List<String>> first,
    Map<String, List<String>> second,
  ) {
    if (first.length != second.length) return false;
    for (final entry in first.entries) {
      final other = second[entry.key];
      if (other == null) return false;
      final a = [...entry.value]..sort();
      final b = [...other]..sort();
      if (!listEquals(a, b)) return false;
    }
    return true;
  }

  void _log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }
}
