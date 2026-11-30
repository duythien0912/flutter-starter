import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/legal_document.dart';

abstract class LegalDocumentsRepository {
  Future<Either<Failure, List<LegalDocument>>> getLegalDocuments();
}
