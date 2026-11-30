// ignore_for_file: invalid_use_of_protected_member
import 'dart:async';

import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/notification/domain/usecases/invalidate_device_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/sync_user_token_usecase.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _Logout with _Unstubbed implements LogoutUseCase {}

class _GetUser with _Unstubbed implements GetCurrentUserUseCase {}

class _Repo with _Unstubbed implements AuthRepository {}

class _Invalidate with _Unstubbed implements InvalidateDeviceUseCase {}

class _PendingRefresh with _Unstubbed implements RefreshCurrentUserUseCase {
  final completer = Completer<Either<Failure, User>>();

  @override
  Future<Either<Failure, User>> call() => completer.future;
}

class _RecordingSync with _Unstubbed implements SyncUserTokenUseCase {
  final triggers = <String>[];

  @override
  Future<void> call({required String trigger}) async => triggers.add(trigger);
}

const _userA = User(userId: 'A', externalId: 'ext-A');

AuthCubit _cubit({
  required RefreshCurrentUserUseCase refresh,
  required SyncUserTokenUseCase sync,
  Future<bool> Function()? optedIn,
}) =>
    AuthCubit(
      logoutUseCase: _Logout(),
      getCurrentUserUseCase: _GetUser(),
      refreshCurrentUserUseCase: refresh,
      authRepository: _Repo(),
      syncUserTokenUseCase: sync,
      invalidateDeviceUseCase: _Invalidate(),
      logger: Logger(level: Level.off),
      onLogout: () {},
      isNotificationOptedIn: optedIn ?? () async => true,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app_badge_plus'),
      (_) async => null,
    );
  });

  group('Given a signed-in user who logs out during a refresh,', () {
    late _PendingRefresh refresh;
    late AuthCubit cubit;
    late Future<bool> refreshed;

    setUp(() async {
      refresh = _PendingRefresh();
      cubit = _cubit(refresh: refresh, sync: _RecordingSync());
      cubit.emit(const AuthAuthenticated(_userA));
      refreshed = cubit.refreshCurrentUser();
      cubit.emit(const AuthUnauthenticated());
      refresh.completer.complete(const Right(User(userId: 'B')));
    });

    tearDown(() => cubit.close());

    test('when the refresh finishes, then the state stays signed out.',
        () async {
      await refreshed;

      expect(cubit.state, isA<AuthUnauthenticated>());
    });

    test('when the refresh finishes, then it reports that nothing was fetched.',
        () async {
      expect(await refreshed, isFalse);
    });
  });

  group('Given a user who turned notifications off in Settings,', () {
    late _RecordingSync sync;
    late AuthCubit cubit;

    setUp(() {
      sync = _RecordingSync();
      cubit = _cubit(
        refresh: _PendingRefresh(),
        sync: sync,
        optedIn: () async => false,
      );
    });

    tearDown(() => cubit.close());

    test('when the user signs in, then the device token is not synced.',
        () async {
      cubit.emitAuthenticated(const AuthAuthenticated(_userA));
      await pumpEventQueue();

      expect(sync.triggers, isEmpty);
    });
  });

  group('Given a user who left notifications on in Settings,', () {
    late _RecordingSync sync;
    late AuthCubit cubit;

    setUp(() {
      sync = _RecordingSync();
      cubit = _cubit(
        refresh: _PendingRefresh(),
        sync: sync,
        optedIn: () async => true,
      );
    });

    tearDown(() => cubit.close());

    test('when the user signs in, then the device token is synced once.',
        () async {
      cubit.emitAuthenticated(const AuthAuthenticated(_userA));
      await pumpEventQueue();

      expect(sync.triggers, hasLength(1));
    });
  });
}
