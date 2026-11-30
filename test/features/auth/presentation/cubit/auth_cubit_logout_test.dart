// ignore_for_file: invalid_use_of_protected_member
import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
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

mixin _Unused {
  @override
  dynamic noSuchMethod(Invocation i) =>
      throw StateError('unused: ${i.memberName}');
}

class _Logout with _Unused implements LogoutUseCase {
  @override
  Future<Either<Failure, void>> call() async => const Right(null);
}

class _GetUser with _Unused implements GetCurrentUserUseCase {}

class _Refresh with _Unused implements RefreshCurrentUserUseCase {}

class _AuthRepo with _Unused implements AuthRepository {}

class _Sync with _Unused implements SyncUserTokenUseCase {}

/// The server call fails, as when the device is offline.
class _OfflineInvalidate with _Unused implements InvalidateDeviceUseCase {
  bool tokenDropped = false;

  @override
  Future<void> call() async => throw Exception('offline');

  @override
  Future<void> withoutServer() async => tokenDropped = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
      'Given the server cannot be told about the device, when the user logs out,',
      () {
    late _OfflineInvalidate invalidate;
    late AuthCubit cubit;

    setUp(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('app_badge_plus'),
        (_) async => null,
      );
      invalidate = _OfflineInvalidate();
      cubit = AuthCubit(
        logoutUseCase: _Logout(),
        getCurrentUserUseCase: _GetUser(),
        refreshCurrentUserUseCase: _Refresh(),
        authRepository: _AuthRepo(),
        syncUserTokenUseCase: _Sync(),
        invalidateDeviceUseCase: invalidate,
        logger: Logger(level: Level.off),
        onLogout: () {},
        isNotificationOptedIn: () async => true,
      );
      cubit.emit(const AuthAuthenticated(User(userId: 'A')));
      await cubit.logout();
      await pumpEventQueue();
    });

    tearDown(() => cubit.close());

    test('then the device push token is dropped so old pushes stop.', () {
      expect(invalidate.tokenDropped, isTrue);
    });

    test('then the user is signed out.', () {
      expect(cubit.state, isA<AuthUnauthenticated>());
    });
  });
}
