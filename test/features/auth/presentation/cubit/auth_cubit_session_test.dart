// ignore_for_file: invalid_use_of_protected_member
import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/domain/entities/auth_tokens.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/notification/domain/usecases/invalidate_device_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/sync_user_token_usecase.dart';
import 'package:app_starter/shared/domain/entities/user.dart';

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _FakeLogout with _Unstubbed implements LogoutUseCase {
  _FakeLogout(this.result);
  final Either<Failure, void> result;

  @override
  Future<Either<Failure, void>> call() async => result;
}

class _FakeGetCurrentUser with _Unstubbed implements GetCurrentUserUseCase {}

class _FakeRefresh with _Unstubbed implements RefreshCurrentUserUseCase {
  _FakeRefresh(this.result);
  final Either<Failure, User> result;

  @override
  Future<Either<Failure, User>> call() async => result;
}

class _FakeAuthRepository with _Unstubbed implements AuthRepository {
  @override
  Future<Either<Failure, void>> clearAuthDataIfCurrent(AuthTokens tokens) async =>
      const Right(null);
}

class _FakeSyncUserToken with _Unstubbed implements SyncUserTokenUseCase {}

class _FakeInvalidateDevice with _Unstubbed implements InvalidateDeviceUseCase {
  @override
  Future<void> call() async {}
}

const _userA = User(userId: 'A');
const _userB = User(userId: 'B');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int logoutCalls;

  AuthCubit build({
    Either<Failure, void> logout = const Right(null),
    Either<Failure, User> refresh = const Right(_userA),
  }) {
    logoutCalls = 0;
    final cubit = AuthCubit(
      logoutUseCase: _FakeLogout(logout),
      getCurrentUserUseCase: _FakeGetCurrentUser(),
      refreshCurrentUserUseCase: _FakeRefresh(refresh),
      authRepository: _FakeAuthRepository(),
      syncUserTokenUseCase: _FakeSyncUserToken(),
      invalidateDeviceUseCase: _FakeInvalidateDevice(),
      logger: Logger(level: Level.off),
      onLogout: () => logoutCalls++,
      isNotificationOptedIn: () async => true,
    );
    cubit.emit(const AuthAuthenticated(_userA));
    return cubit;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app_badge_plus'),
      (_) async => null,
    );
  });

  group('refreshCurrentUser', () {
    test('Given a server failure, when refreshed, then the session stays.',
        () async {
      final cubit = build(refresh: Left(ServerFailure()));
      addTearDown(cubit.close);

      final ok = await cubit.refreshCurrentUser();

      expect(ok, isFalse);
      expect(cubit.state, const AuthAuthenticated(_userA));
      expect(logoutCalls, 0);
    });

    test('Given a network failure, when refreshed, then the session stays.',
        () async {
      final cubit = build(refresh: Left(NetworkFailure()));
      addTearDown(cubit.close);

      final ok = await cubit.refreshCurrentUser();

      expect(ok, isFalse);
      expect(cubit.state, const AuthAuthenticated(_userA));
      expect(logoutCalls, 0);
    });

    test('success emits the fresh user and returns true', () async {
      final cubit = build(refresh: const Right(_userB));
      addTearDown(cubit.close);

      final ok = await cubit.refreshCurrentUser();

      expect(ok, isTrue);
      expect(cubit.state, const AuthAuthenticated(_userB));
      expect(logoutCalls, 0);
    });
  });

  group('logout', () {
    test('signs out and cleans up when logoutUseCase fails', () async {
      final cubit = build(logout: Left(CacheFailure()));
      addTearDown(cubit.close);

      await cubit.logout();

      expect(logoutCalls, 1);
      expect(cubit.state, isA<AuthUnauthenticated>());
    });

    test('signs out and cleans up on success', () async {
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.logout();

      expect(logoutCalls, 1);
      expect(cubit.state, isA<AuthUnauthenticated>());
    });
  });
}
