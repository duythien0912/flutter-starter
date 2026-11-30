import 'package:dartz/dartz.dart';
import '../../../../core/data/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/legal_document.dart';
import '../../domain/repositories/legal_documents_repository.dart';
import '../datasources/legal_documents_remote_datasource.dart';

class LegalDocumentsRepositoryImpl extends BaseRepository
    implements LegalDocumentsRepository {
  final LegalDocumentsRemoteDataSource remoteDataSource;

  LegalDocumentsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<LegalDocument>>> getLegalDocuments() async {
    return handleRepositoryCall(
      () async {
        final response = await remoteDataSource.getLegalDocuments();
        return response.toEntities();
      },
      errorContext: 'Failed to fetch legal documents',
    );
  }
}
