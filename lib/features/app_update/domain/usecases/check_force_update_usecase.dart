import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/version_utils.dart';
import '../repositories/app_update_repository.dart';

sealed class AppUpdateCheckResult {
  const AppUpdateCheckResult();
}

final class AppUpdateRequired extends AppUpdateCheckResult {
  final String storeUrl;
  const AppUpdateRequired(this.storeUrl);
}

final class AppUpdateNotRequired extends AppUpdateCheckResult {
  const AppUpdateNotRequired();
}

class CheckForceUpdateUseCase {
  final AppUpdateRepository repository;

  final bool Function() isAndroid;

  final Future<String> Function() currentVersion;

  static bool _defaultIsAndroid() => Platform.isAndroid;

  static Future<String> _defaultCurrentVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  CheckForceUpdateUseCase(
    this.repository, {
    bool Function()? isAndroid,
    Future<String> Function()? currentVersion,
  })  : isAndroid = isAndroid ?? _defaultIsAndroid,
        currentVersion = currentVersion ?? _defaultCurrentVersion;

  Future<Either<Failure, AppUpdateCheckResult>> call() async {
    final result = await repository.getUpdateConfig();

    return await result.fold(
      (_) => Future.value(const Right(AppUpdateNotRequired())),
      (config) async {
        final String installedVersion;
        try {
          installedVersion = await currentVersion();
        } catch (_) {
          // Same as an unreadable config: never block the app on it.
          return const Right(AppUpdateNotRequired());
        }

        final minimumVersion = isAndroid()
            ? config.minimumVersionAndroid
            : config.minimumVersionIos;

        if (!VersionUtils.isCurrentVersionLower(
          installedVersion,
          minimumVersion,
        )) {
          return const Right(AppUpdateNotRequired());
        }

        final storeUrl =
            isAndroid() ? config.storeUrlAndroid : config.storeUrlIos;

        return Right(AppUpdateRequired(storeUrl));
      },
    );
  }
}
