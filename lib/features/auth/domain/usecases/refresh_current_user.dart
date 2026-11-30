import 'package:dartz/dartz.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/shared/domain/entities/user.dart';

class RefreshCurrentUserUseCase {
  final AuthRepository authRepository;

  RefreshCurrentUserUseCase(this.authRepository);

  Future<Either<Failure, User>> call() async {
    return await authRepository.getUserDetails();
  }
}
