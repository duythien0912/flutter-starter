import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';

/// Repository contract for closing an account.
abstract class CloseAccountRepository {
  /// Submit closure feedback then close the account.
  ///
  /// [message] — the resolved message to send to the feedback endpoint.
  Future<Either<Failure, void>> submitFeedbackAndClose(String message);
}
