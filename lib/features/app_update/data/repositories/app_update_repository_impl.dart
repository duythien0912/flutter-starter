import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/update_config.dart';
import '../../domain/repositories/app_update_repository.dart';
import '../datasources/app_update_remote_datasource.dart';

class AppUpdateRepositoryImpl implements AppUpdateRepository {
  final AppUpdateRemoteDatasource datasource;

  AppUpdateRepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, UpdateConfig>> getUpdateConfig() {
    return datasource.getUpdateConfig();
  }
}
