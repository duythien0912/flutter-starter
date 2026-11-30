import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_links/app_links.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:logger/logger.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/core/l10n/remote_aware_localizations_delegate.dart';
import 'package:app_starter/core/router/app_router.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/core/services/app_background_refresh_service.dart';
import 'package:app_starter/core/services/firebase_messaging_service.dart';
import 'package:app_starter/core/services/language_service.dart';
import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';
import 'package:app_starter/core/theme/app_theme.dart';
import 'package:app_starter/features/app_update/presentation/cubit/app_update_cubit.dart';
import 'package:app_starter/features/app_update/presentation/cubit/app_update_state.dart';
import 'package:app_starter/features/app_update/presentation/widgets/force_update_overlay.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_cubit.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/code_push/presentation/widgets/code_push_overlay.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:app_starter/shared/widgets/connectivity_banner.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  // Above RemoteConfigService's own 10s fetch timeout, so it only fires when RC never initialized.
  static const _remoteConfigReadyTimeout = Duration(seconds: 15);

  late final AuthCubit _authCubit;
  late final NotificationCubit _notificationCubit;
  late final AppRouter _appRouter;
  late final AppDeeplinkHandler _appDeeplinkHandler;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<Uri>? _appLinksSubscription;
  late final LanguageService _languageService;
  late final RemoteStringsService _remoteStrings;
  late final AppUpdateCubit _appUpdateCubit;
  late final CodePushCubit _codePushCubit;
  late final AppBackgroundRefreshService _appBackgroundRefreshService;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authCubit = getIt<AuthCubit>();
    _notificationCubit = getIt<NotificationCubit>();
    _appRouter = AppRouter(authCubit: _authCubit);
    _languageService = getIt<LanguageService>();
    _remoteStrings = getIt<RemoteStringsService>();
    _appUpdateCubit = getIt<AppUpdateCubit>();
    _codePushCubit = getIt<CodePushCubit>();
    _appBackgroundRefreshService = getIt<AppBackgroundRefreshService>();
    unawaited(_appBackgroundRefreshService.startMonitoring());
    getIt<ScreenTracker>().attach(_appRouter.router);
    _appDeeplinkHandler = getIt<AppDeeplinkHandler>()
      ..attachRouter(_appRouter.router);
    setUnauthorizedCallback(_authCubit.forceLogout);
    unawaited(_initializeServices());
    unawaited(_bootstrapUpdateFlows());
  }

  // Session tracking and app links come first and on their own, so a failed
  // or slow push setup can't leave deeplinks dead.
  Future<void> _initializeServices() async {
    _listenToSession();
    _initializeAppLinks();
    await _initializeNotification();
    await _initializeFirebaseMessaging();
  }

  void _listenToSession() {
    void onState(AuthState state) {
      if (state is AuthAuthenticated) {
        _appDeeplinkHandler.onSessionChanged(signedIn: true);
      } else if (state is AuthUnauthenticated) {
        _appDeeplinkHandler.onSessionChanged(signedIn: false);
      }
    }

    onState(_authCubit.state);
    _authSubscription = _authCubit.stream.listen(onState);
  }

  void _initializeAppLinks() {
    // The stream also emits the launch link, so getInitialLink would repeat it.
    _appLinksSubscription = AppLinks().uriLinkStream.listen(_handleIncomingUri);
  }

  void _handleIncomingUri(Uri uri) {
    final path = AppDeeplinkHandler.parseDeeplinkUri(uri.toString());
    if (path != null && path.isNotEmpty) {
      _appDeeplinkHandler.handleDeepLink(path, deeplinkUrl: path);
    }
  }

  Future<void> _initializeNotification() async {
    final logger = getIt<Logger>();
    try {
      await getIt<NotificationRepository>().initialize(
        config: EnvironmentManager.config,
      );
    } catch (e) {
      logger.e('Notification initialization failed', error: e);
    }
  }

  Future<void> _syncTokenIfOptedIn(String trigger) async {
    if (_authCubit.state is! AuthAuthenticated) return;
    if (!await SettingsCubit.isNotificationOptedIn()) return;
    await getIt<NotificationRepository>().syncUserToken(trigger: trigger);
  }

  Future<void> _initializeFirebaseMessaging() async {
    final logger = getIt<Logger>();
    try {
      await FirebaseMessagingService.instance.initialize(
        onNotificationReceived: () async {
          getIt<AppEventBus>().fire(const NotificationReceivedEvent());
        },
        handleNotificationDeepLink: (String? path, Object? extra) {
          getIt<AppEventBus>().fire(NotificationTappedEvent(extra));
          return _appDeeplinkHandler.handleNotificationDeepLink(
            path,
            extra: extra,
          );
        },
        onTokenRefreshed: (String _) =>
            _syncTokenIfOptedIn(AnalyticsNotificationTriggers.tokenRefresh),
        syncToken: () =>
            _syncTokenIfOptedIn(AnalyticsNotificationTriggers.appResume),
      );
    } catch (e) {
      logger.e('Firebase Messaging initialization failed', error: e);
    }
  }

  // Force update runs first, and a required update skips the code-push flow.
  Future<void> _bootstrapUpdateFlows() async {
    // Bounded: when Firebase init failed, RC `ready` never resolves, yet force update must still run.
    await getIt<RemoteConfigService>()
        .ready
        .timeout(_remoteConfigReadyTimeout, onTimeout: () {});
    await _appUpdateCubit.checkForUpdate();
    if (_appUpdateCubit.state is AppUpdateRequired) return;
    unawaited(_codePushCubit.evaluate());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authCubit.close();
    _notificationCubit.close();
    _authSubscription?.cancel();
    _appLinksSubscription?.cancel();
    unawaited(FirebaseMessagingService.instance.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _appBackgroundRefreshService.handleAppResumed();
      unawaited(FirebaseMessagingService.instance.syncTokenOnResume());
      unawaited(_bootstrapUpdateFlows());
    }
  }

  @override
  Widget build(BuildContext context) {
    return SentryScreenshotWidget(
      child: ScreenUtilInit(
        ensureScreenSize: true,
        designSize: const Size(375, 812),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _authCubit),
            BlocProvider.value(value: _notificationCubit),
            BlocProvider.value(value: _appUpdateCubit),
            BlocProvider.value(value: _codePushCubit),
          ],
          child: AnimatedBuilder(
            animation: Listenable.merge([_languageService, _remoteStrings]),
            builder: (context, child) {
              return MaterialApp.router(
                title: EnvironmentManager.config.appName,
                debugShowCheckedModeBanner:
                    EnvironmentManager.config.showDebugBanner,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: ThemeMode.light,
                locale: _languageService.locale,
                localizationsDelegates: [
                  RemoteAwareLocalizationsDelegate(_remoteStrings),
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: LanguageService.supportedLocales,
                routerConfig: _appRouter.router,
                builder: (context, child) {
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle.dark,
                    child: Navigator(
                      key: _navigatorKey,
                      onGenerateRoute: (_) => MaterialPageRoute(
                        builder: (_) =>
                            BlocBuilder<AppUpdateCubit, AppUpdateState>(
                          buildWhen: (previous, current) =>
                              previous is AppUpdateRequired ||
                              current is AppUpdateRequired,
                          builder: (context, updateState) {
                            final appChild = ConnectivityBanner(
                              child: child ?? const SizedBox.shrink(),
                            );
                            if (updateState is AppUpdateRequired) {
                              return Stack(
                                children: [
                                  appChild,
                                  ForceUpdateOverlay(
                                    storeUrl: updateState.storeUrl,
                                  ),
                                ],
                              );
                            }
                            return Stack(
                              children: [
                                appChild,
                                const CodePushOverlay(),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
