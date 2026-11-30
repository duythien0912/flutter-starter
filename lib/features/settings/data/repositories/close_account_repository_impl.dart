import 'package:dartz/dartz.dart';
import '../../../../core/data/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/close_account_repository.dart';
import '../datasources/close_account_remote_datasource.dart';

class CloseAccountRepositoryImpl extends BaseRepository
    implements CloseAccountRepository {
  final CloseAccountRemoteDataSource remoteDataSource;

  CloseAccountRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, void>> submitFeedbackAndClose(String message) async {
    return handleRepositoryCall(
      () async {
        await remoteDataSource.submitFeedback(message);
        await remoteDataSource.closeAccount();
      },
      errorContext: 'Failed to close account',
    );
  }
}
