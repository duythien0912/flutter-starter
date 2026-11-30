import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/update_config.dart';

abstract class AppUpdateRepository {
  Future<Either<Failure, UpdateConfig>> getUpdateConfig();
}
