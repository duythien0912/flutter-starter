import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/close_account_repository.dart';

class CloseAccountUseCase {
  final CloseAccountRepository repository;

  const CloseAccountUseCase(this.repository);

  Future<Either<Failure, void>> call(String message) =>
      repository.submitFeedbackAndClose(message);
}
