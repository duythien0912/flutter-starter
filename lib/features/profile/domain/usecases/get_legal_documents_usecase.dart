import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/legal_document.dart';
import '../repositories/legal_documents_repository.dart';

class GetLegalDocumentsUseCase {
  final LegalDocumentsRepository repository;

  GetLegalDocumentsUseCase(this.repository);

  Future<Either<Failure, List<LegalDocument>>> call() async {
    return repository.getLegalDocuments();
  }
}
