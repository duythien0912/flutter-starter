import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/auth_repository.dart';

class RequestOtpUseCase {
  final AuthRepository repository;

  RequestOtpUseCase(this.repository);

  Future<Either<Failure, void>> call({required String phone}) {
    return repository.requestOtp(phone: phone);
  }
}
