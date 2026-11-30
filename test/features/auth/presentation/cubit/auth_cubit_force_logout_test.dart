// ignore_for_file: invalid_use_of_protected_member
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/notification/domain/usecases/invalidate_device_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/sync_user_token_usecase.dart';
import 'package:app_starter/shared/domain/entities/user.dart';

mixin _Unused {
  @override
  dynamic noSuchMethod(Invocation i) =>
      throw StateError('unused: ${i.memberName}');
}

class _Logout with _Unused implements LogoutUseCase {}

class _GetUser with _Unused implements GetCurrentUserUseCase {}

class _Refresh with _Unused implements RefreshCurrentUserUseCase {}

class _AuthRepo with _Unused implements AuthRepository {}

class _Sync with _Unused implements SyncUserTokenUseCase {}

class _Invalidate with _Unused implements InvalidateDeviceUseCase {
  _Invalidate(this.calls, {required this.fail});
  final List<String> calls;
  final bool fail;

  @override
  Future<void> withoutServer() async {
    calls.add('withoutServer');
    if (fail) throw Exception('no token');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const badge = MethodChannel('app_badge_plus');
  final calls = <String>[];
  late int onLogoutCalls;

  AuthCubit build({required bool fail}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(badge, (call) async {
      calls.add('${call.method}(${call.arguments['count']})');
      if (fail) throw PlatformException(code: 'unsupported');
      return null;
    });
    final cubit = AuthCubit(
      logoutUseCase: _Logout(),
      getCurrentUserUseCase: _GetUser(),
      refreshCurrentUserUseCase: _Refresh(),
      authRepository: _AuthRepo(),
      syncUserTokenUseCase: _Sync(),
      invalidateDeviceUseCase: _Invalidate(calls, fail: fail),
      logger: Logger(level: Level.off),
      onLogout: () => onLogoutCalls++,
      isNotificationOptedIn: () async => true,
    );
    cubit.emit(const AuthAuthenticated(User(userId: 'A')));
    return cubit;
  }

  setUp(() {
    calls.clear();
    onLogoutCalls = 0;
  });

  test('forced logout drops the device token and clears the badge', () async {
    final cubit = build(fail: false);
    cubit.forceLogout();
    await pumpEventQueue();

    expect(calls, ['withoutServer', 'updateBadge(0)']);
    expect(onLogoutCalls, 1);
    expect(cubit.state, isA<AuthUnauthenticated>());
  });

  test('forced logout still signs out when both fail', () async {
    final cubit = build(fail: true);
    cubit.forceLogout();
    await pumpEventQueue();

    expect(calls, ['withoutServer', 'updateBadge(0)']);
    expect(onLogoutCalls, 1);
    expect(cubit.state, isA<AuthUnauthenticated>());
  });
}
