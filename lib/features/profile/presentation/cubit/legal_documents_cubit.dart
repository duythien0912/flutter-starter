import 'package:logger/logger.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';
import '../../domain/usecases/get_legal_documents_usecase.dart';
import 'legal_documents_state.dart';

class LegalDocumentsCubit extends SafeCubit<LegalDocumentsState> {
  final GetLegalDocumentsUseCase getLegalDocumentsUseCase;
  final Logger _logger = Logger();

  LegalDocumentsCubit({required this.getLegalDocumentsUseCase})
      : super(const LegalDocumentsInitial()) {
    loadDocuments();
  }

  Future<void> loadDocuments() async {
    safeEmit(const LegalDocumentsLoading());

    final result = await getLegalDocumentsUseCase.call();

    result.fold(
      (failure) {
        _logger.e('Failed to load legal documents: ${failure.message}');
        safeEmit(LegalDocumentsError(failure.message));
      },
      (documents) {
        _logger.i('Loaded ${documents.length} legal documents');
        safeEmit(LegalDocumentsLoaded(documents));
      },
    );
  }
}
