import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/app_update/domain/entities/update_config.dart';
import 'package:app_starter/features/app_update/domain/repositories/app_update_repository.dart';
import 'package:app_starter/features/app_update/domain/usecases/check_force_update_usecase.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _FakeRepository implements AppUpdateRepository {
  _FakeRepository(this.result);

  final Either<Failure, UpdateConfig> result;

  @override
  Future<Either<Failure, UpdateConfig>> getUpdateConfig() async => result;
}

const _config = UpdateConfig(
  minimumVersionAndroid: '2.0.0',
  minimumVersionIos: '3.0.0',
  storeUrlAndroid: 'https://play.example.com',
  storeUrlIos: 'https://apps.example.com',
);

Future<AppUpdateCheckResult> _check({
  required String installed,
  required bool android,
  Either<Failure, UpdateConfig> config = const Right(_config),
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'app',
    packageName: 'com.example.app',
    version: installed,
    buildNumber: '1',
    buildSignature: '',
  );
  final result = await CheckForceUpdateUseCase(
    _FakeRepository(config),
    isAndroid: () => android,
  )();
  return result.getOrElse(() => const AppUpdateNotRequired());
}

void main() {
  group('Given Android requires 2.0.0, when version 1.9.0 is installed,', () {
    test('then the update is required with the Android store url', () async {
      final result = await _check(installed: '1.9.0', android: true);

      expect(result, isA<AppUpdateRequired>());
      expect(
          (result as AppUpdateRequired).storeUrl, 'https://play.example.com');
    });
  });

  group('Given iOS requires 3.0.0, when version 3.0.0 is installed,', () {
    test('then no update is required', () async {
      final result = await _check(installed: '3.0.0', android: false);

      expect(result, isA<AppUpdateNotRequired>());
    });
  });

  group('Given iOS requires 3.0.0, when version 2.9.9 is installed,', () {
    test('then the update is required with the iOS store url', () async {
      final result = await _check(installed: '2.9.9', android: false);

      expect(
          (result as AppUpdateRequired).storeUrl, 'https://apps.example.com');
    });
  });

  group('Given the installed version cannot be read, when the check runs,', () {
    test('then no update is required', () async {
      final result = await CheckForceUpdateUseCase(
        _FakeRepository(const Right(_config)),
        isAndroid: () => true,
        currentVersion: () async => throw Exception('channel down'),
      )();

      expect(
        result.getOrElse(() => throw StateError('expected Right')),
        isA<AppUpdateNotRequired>(),
      );
    });
  });

  group('Given the config cannot be read, when the check runs,', () {
    test('then no update is required', () async {
      final result = await _check(
        installed: '1.0.0',
        android: true,
        config: const Left(ServerFailure('boom')),
      );

      expect(result, isA<AppUpdateNotRequired>());
    });
  });
}
