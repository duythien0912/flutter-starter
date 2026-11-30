import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/pages/login_page.dart';
import 'package:app_starter/features/auth/presentation/pages/otp_confirm_page.dart';
import 'package:app_starter/features/home/presentation/pages/home_page.dart';
import 'package:app_starter/features/notification/presentation/pages/notifications_page.dart';
import 'package:app_starter/features/profile/presentation/pages/profile_page.dart';
import 'package:app_starter/features/settings/presentation/pages/settings_page.dart';
import 'package:app_starter/features/splash/presentation/pages/splash_page.dart';
import 'app_routes.dart';
import 'section_entrance_page.dart';
import 'scaffold_with_nav_bar.dart';
import '../../shared/widgets/error_page.dart';
import '../../shared/widgets/w_webview.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class AppRouter {
  AppRouter({required this.authCubit});

  final AuthCubit authCubit;

  late final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: GoRouterRefreshStream(authCubit.stream),
    redirect: _redirect,
    observers: [
      SentryNavigatorObserver(),
    ],
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => const NoTransitionPage(
          child: SplashPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => BlocProvider(
          create: (_) => PhoneAuthCubit(
            requestOtpUseCase: getIt(),
            otpLoginUseCase: getIt(),
            onAuthenticated: authCubit.emitAuthenticated,
          ),
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.otpConfirm,
        name: 'otp-confirm',
        redirect: (context, state) {
          final extra = state.extra;
          if (extra is! Map<String, dynamic>) return AppRoutes.login;
          if (extra['phone'] == null || extra['cubit'] == null) {
            return AppRoutes.login;
          }
          return null;
        },
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return BlocProvider.value(
            value: extra['cubit'] as PhoneAuthCubit,
            child: OtpConfirmPage(phone: extra['phone'] as String),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) => NoTransitionPage(
          child: ScaffoldWithNavBar(child: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                pageBuilder: (context, state) => SectionEntrancePage(
                  key: state.pageKey,
                  name: state.name,
                  child: const HomePage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  name: state.name,
                  child: const ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.webview,
        name: 'webview',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final url = extra?['url']?.toString() ??
              state.uri.queryParameters['url']?.toString() ??
              '';
          final title =
              extra?['title'] as String? ?? state.uri.queryParameters['title'];
          return WWebviewPage(
            url: url,
            title: title,
          );
        },
      ),
    ],
    errorBuilder: (context, state) => WErrorPage(
      error: state.error,
      onBackToHome: () => context.go(AppRoutes.home),
    ),
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    if (location == AppRoutes.splash) return null;

    final isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.otpConfirm;
    if (authCubit.state is! AuthAuthenticated) {
      return isAuthRoute ? null : AppRoutes.login;
    }
    return isAuthRoute ? AppRoutes.home : null;
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  late final dynamic _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
