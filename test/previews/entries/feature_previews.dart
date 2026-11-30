import 'dart:ui' show ImageFilter;

import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/core/router/scaffold_with_nav_bar.dart';
import 'package:app_starter/core/router/section_entrance_page.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_state.dart';
import 'package:app_starter/features/auth/presentation/pages/login_page.dart';
import 'package:app_starter/features/auth/presentation/pages/otp_confirm_page.dart';
import 'package:app_starter/features/home/presentation/pages/home_page.dart';
import 'package:app_starter/features/notification/domain/entities/notification_message.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';
import 'package:app_starter/features/notification/presentation/pages/notifications_page.dart';
import 'package:app_starter/features/profile/domain/entities/legal_document.dart';
import 'package:app_starter/features/profile/presentation/pages/profile_page.dart';
import 'package:app_starter/features/profile/presentation/widgets/logout_dialog.dart';
import 'package:app_starter/features/splash/presentation/pages/splash_page.dart';
import 'package:app_starter/features/settings/presentation/pages/settings_page.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:app_starter/shared/widgets/wbutton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';

import '../feature_fakes.dart';
import '../preview_entry.dart';

const _authGroup = 'Auth';
const _notificationsGroup = 'Notifications';
const _profileGroup = 'Profile and settings';
const _homeGroup = 'Home';

const _user = User(
  userId: 'u-1001',
  externalId: 'ext-1001',
  firstname: 'An',
  lastname: 'Nguyễn Văn',
  mobile: '+84912345678',
  email: 'an.nguyen@example.com',
);

const _legalDocuments = [
  LegalDocument(id: 1, name: 'Terms of service', slug: 'terms'),
  LegalDocument(id: 2, name: 'Privacy policy', slug: 'privacy'),
];

/// Previews for the feature screens, rendered as the real pages in context.
///
/// Each page gets a cubit parked in a fixed state, or a fake repository, and
/// the safe-area padding of a phone. See `feature_fakes.dart`.
final List<PreviewEntry> featurePreviews = [
  // ── Auth ───────────────────────────────────────────────────────────────────
  PreviewEntry(
    'Login page empty',
    (context) => _login(const PhoneAuthInitial()),
    group: _authGroup,
    scaffold: false,
    prepare: fakeSystemInsets,
  ),
  PreviewEntry(
    'Login page phone filled',
    (context) => _login(const PhoneAuthInitial()),
    group: _authGroup,
    scaffold: false,
    prepare: fakeSystemInsets,
    interact: (tester) => _typePhone(tester, '0912345678'),
  ),
  PreviewEntry(
    'Login page invalid phone',
    (context) => _login(const PhoneAuthInitial()),
    group: _authGroup,
    scaffold: false,
    prepare: fakeSystemInsets,
    interact: (tester) async {
      await _typePhone(tester, '09123');
      await tester.tap(find.byType(WButton));
      await tester.pump();
    },
  ),
  PreviewEntry(
    'Login page loading',
    (context) => _login(const PhoneAuthOtpRequesting()),
    group: _authGroup,
    scaffold: false,
    prepare: fakeSystemInsets,
    interact: (tester) => _typePhone(tester, '0912345678'),
  ),
  PreviewEntry(
    'OTP page empty',
    (context) => _otp(const PhoneAuthInitial()),
    group: _authGroup,
    scaffold: false,
    prepare: _prepareOtp,
  ),
  PreviewEntry(
    'OTP page wrong code',
    (context) => _otp(const PhoneAuthInitial()),
    group: _authGroup,
    scaffold: false,
    prepare: _prepareOtp,
    interact: (tester) async {
      // An empty message makes the page show its own "wrong code" copy.
      tester
          .element(find.byType(OtpConfirmPage))
          .read<PhoneAuthCubit>()
          .safeEmit(const PhoneAuthOtpError(''));
      await tester.pump();
    },
  ),
  PreviewEntry(
    'OTP page loading',
    (context) => _otp(const PhoneAuthOtpVerifying()),
    group: _authGroup,
    scaffold: false,
    prepare: _prepareOtp,
  ),
  PreviewEntry(
    'Splash page',
    (context) => BlocProvider<AuthCubit>(
      create: (_) => PreviewAuthCubit(const AuthLoading()),
      child: const SplashPage(),
    ),
    group: _authGroup,
    scaffold: false,
    prepare: fakeSystemInsets,
  ),

  // ── Notifications ──────────────────────────────────────────────────────────
  PreviewEntry(
    'Notifications loading',
    (context) => const NotificationsPage(),
    group: _notificationsGroup,
    scaffold: false,
    prepare: (tester) => _prepareInbox(
      tester,
      PreviewNotificationRepo(answer: InboxAnswer.hang),
      seed: const NotificationLoading(unreadCount: 3),
    ),
  ),
  PreviewEntry(
    'Notifications list',
    (context) => const NotificationsPage(),
    group: _notificationsGroup,
    scaffold: false,
    prepare: (tester) => _prepareInbox(
      tester,
      PreviewNotificationRepo(inbox: _inboxMessages(), unread: 4),
    ),
  ),
  PreviewEntry(
    'Notifications empty',
    (context) => const NotificationsPage(),
    group: _notificationsGroup,
    scaffold: false,
    prepare: (tester) => _prepareInbox(tester, PreviewNotificationRepo()),
  ),
  PreviewEntry(
    'Notifications error',
    (context) => const NotificationsPage(),
    group: _notificationsGroup,
    scaffold: false,
    prepare: (tester) => _prepareInbox(
      tester,
      PreviewNotificationRepo(answer: InboxAnswer.fail),
    ),
  ),
  PreviewEntry(
    'Notifications permission remind',
    (context) => const NotificationsPage(),
    group: _notificationsGroup,
    scaffold: false,
    prepare: (tester) => _prepareInbox(
      tester,
      PreviewNotificationRepo(
        inbox: _inboxMessages(),
        unread: 4,
        permissionEnabled: false,
      ),
    ),
  ),

  // ── Profile and settings ───────────────────────────────────────────────────
  PreviewEntry(
    'Profile page',
    (context) => _profile(),
    group: _profileGroup,
    prepare: _prepareProfile,
  ),
  PreviewEntry(
    'Settings page vi selected',
    (context) => _settings(),
    group: _profileGroup,
    scaffold: false,
    prepare: (tester) => _prepareSettings(tester, language: const Locale('vi')),
  ),
  PreviewEntry(
    'Settings page en selected',
    (context) => _settings(),
    group: _profileGroup,
    scaffold: false,
    prepare: (tester) => _prepareSettings(tester, language: const Locale('en')),
  ),
  PreviewEntry(
    'Logout dialog',
    (context) => Stack(
      fit: StackFit.expand,
      children: [
        _profile(),
        // The barrier and backdrop blur `showLogoutDialog` puts under the card.
        const ColoredBox(color: Color(0x1A000000)),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: const LogoutDialog(),
        ),
      ],
    ),
    group: _profileGroup,
    prepare: _prepareProfile,
  ),
  PreviewEntry(
    'Delete account sheet',
    (context) => _settings(),
    group: _profileGroup,
    scaffold: false,
    prepare: (tester) => _prepareSettings(tester, language: const Locale('vi')),
    // The sheet body is private to lib/, so open it the way a user does.
    interact: (tester) async {
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pump();
    },
  ),

  // ── Home ───────────────────────────────────────────────────────────────────
  PreviewEntry(
    'Home page in shell',
    (context) => MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) => PreviewAuthCubit(const AuthAuthenticated(_user)),
        ),
        BlocProvider<NotificationCubit>.value(
          value: getIt<NotificationCubit>(),
        ),
      ],
      child: const _ShellPreview(),
    ),
    group: _homeGroup,
    scaffold: false,
    prepare: (tester) async {
      await _prepareProfile(tester);
      getIt.registerSingleton<AppDeeplinkHandler>(AppDeeplinkHandler());
      getIt.registerSingleton<NotificationRepository>(PreviewNotificationRepo());
      getIt.registerSingleton<Logger>(Logger(level: Level.off));
    },
  ),
];

// ── Builders ─────────────────────────────────────────────────────────────────

Widget _login(PhoneAuthState seed) => BlocProvider<PhoneAuthCubit>(
      create: (_) => PreviewPhoneAuthCubit(seed),
      child: const LoginPage(),
    );

Widget _otp(PhoneAuthState seed) => BlocProvider<PhoneAuthCubit>(
      create: (_) => PreviewPhoneAuthCubit(seed),
      child: const OtpConfirmPage(phone: '0912345678'),
    );

/// The profile tab as the router builds it: the signed-in user, the unread
/// badge from the app-wide notification cubit, the legal documents.
Widget _profile() => MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) => PreviewAuthCubit(const AuthAuthenticated(_user)),
        ),
        BlocProvider<NotificationCubit>.value(
          value: getIt<NotificationCubit>(),
        ),
      ],
      child: const ProfilePage(),
    );

Widget _settings() => BlocProvider<AuthCubit>(
      create: (_) => PreviewAuthCubit(const AuthAuthenticated(_user)),
      child: const SettingsPage(),
    );

/// The home and profile tabs behind the real [ScaffoldWithNavBar], routed the
/// way `AppRouter` does, minus the auth redirect.
class _ShellPreview extends StatefulWidget {
  const _ShellPreview();

  @override
  State<_ShellPreview> createState() => _ShellPreviewState();
}

class _ShellPreviewState extends State<_ShellPreview> {
  late final GoRouter _router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) => NoTransitionPage(
          child: ScaffoldWithNavBar(child: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) => SectionEntrancePage(
                  key: state.pageKey,
                  child: const HomePage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Router.withConfig(config: _router);
}

// ── Prepare and interact ─────────────────────────────────────────────────────

Future<void> _typePhone(WidgetTester tester, String digits) async {
  await tester.enterText(find.byType(TextField), digits);
  await tester.pump();
}

Future<void> _prepareOtp(WidgetTester tester) async {
  fakeSystemInsets(tester);
  fakeSmsAutofill(tester);
}

Future<void> _prepareInbox(
  WidgetTester tester,
  PreviewNotificationRepo repo, {
  NotificationState seed = const NotificationInitial(),
}) async {
  fakeSystemInsets(tester);
  await setUpAppGlobals(tester);
  await useEmptyGetIt();
  registerNotificationCubit(previewNotificationCubit(repo, seed: seed));
}

Future<void> _prepareProfile(WidgetTester tester) async {
  fakeSystemInsets(tester);
  await setUpAppGlobals(tester);
  await useEmptyGetIt();
  registerProfileAndSettingsFakes(
    language: const Locale('vi'),
    legalDocuments: _legalDocuments,
  );
  registerNotificationCubit(
    previewNotificationCubit(
      PreviewNotificationRepo(),
      seed: const NotificationInitial(unreadCount: 3),
    ),
  );
}

Future<void> _prepareSettings(
  WidgetTester tester, {
  required Locale language,
}) async {
  fakeSystemInsets(tester);
  await setUpAppGlobals(tester);
  await useEmptyGetIt();
  registerProfileAndSettingsFakes(
    language: language,
    legalDocuments: _legalDocuments,
  );
}

// ── Data ─────────────────────────────────────────────────────────────────────

/// Eight messages: read and unread, an empty body, a long title, a long title
/// and body, and a title with one very long unbreakable word. Times are
/// relative to now so every time format shows.
List<NotificationMessage> _inboxMessages() {
  final now = DateTime.now();
  NotificationMessage message(
    int id,
    String title,
    String body,
    Duration ago, {
    bool read = false,
  }) =>
      NotificationMessage(
        id: id,
        channel: 'push',
        subject: title,
        body: body,
        status: read ? MessageStatus.read : MessageStatus.sent,
        createdAt: now.subtract(ago),
      );

  return [
    message(
      1,
      'Welcome to App Starter',
      'Your account is ready. Tap to take a quick tour of the app.',
      const Duration(minutes: 2),
    ),
    message(
      2,
      'Your order #A-20481 has been confirmed and is being prepared for '
          'delivery to your saved address',
      'We will let you know as soon as the courier picks it up. Delivery '
          'usually takes two to three working days, and you can follow every step '
          'from the order page at any time.',
      const Duration(hours: 1, minutes: 20),
    ),
    message(
      3,
      'Password changed',
      'Your password was changed. If this was not you, contact support.',
      const Duration(hours: 3),
      read: true,
    ),
    message(
      4,
      'New sign-in on another device',
      'A new device signed in to your account.',
      const Duration(hours: 26),
    ),
    message(
      5,
      'Scheduled maintenance this weekend: the app may be unavailable between '
          '01:00 and 03:00 on Sunday',
      'We are upgrading our servers. Nothing is lost, and everything is back '
          'as soon as the work is done. Thank you for your patience while we make '
          'the app faster and more reliable for everyone.',
      const Duration(days: 3),
      read: true,
    ),
    message(
      6,
      'Reference ORDER-2026-11-27-000012345678901234567890-ABCDEFGHIJKLMNOP',
      'Keep this reference for your records.',
      const Duration(days: 4),
    ),
    message(7, 'Weekend offer', '', const Duration(days: 6)),
    message(
      8,
      'Rate your last visit',
      'Tell us how it went.',
      const Duration(days: 12),
      read: true,
    ),
  ];
}
