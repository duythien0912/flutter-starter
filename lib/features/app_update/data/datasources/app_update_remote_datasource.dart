import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/remote_config_service.dart';
import '../models/update_config_model.dart';

abstract class AppUpdateRemoteDatasource {
  Future<Either<Failure, UpdateConfigModel>> getUpdateConfig();
}

class FirebaseAppUpdateRemoteDatasource implements AppUpdateRemoteDatasource {
  final RemoteConfigService _remoteConfigService;

  FirebaseAppUpdateRemoteDatasource(this._remoteConfigService);

  @override
  Future<Either<Failure, UpdateConfigModel>> getUpdateConfig() async {
    try {
      try {
        await _remoteConfigService.fetchAndActivate();
      } catch (_) {
        // Offline or throttled: the last activated values still gate the app.
      }

      return Right(
        UpdateConfigModel(
          minimumVersionAndroid:
              _remoteConfigService.getString(keyMinVersionAndroid),
          minimumVersionIos: _remoteConfigService.getString(keyMinVersionIos),
          storeUrlAndroid: _remoteConfigService.getString(keyStoreUrlAndroid),
          storeUrlIos: _remoteConfigService.getString(keyStoreUrlIos),
        ),
      );
    } catch (_) {
      return const Left(ServerFailure('Failed to fetch remote config'));
    }
  }
}
