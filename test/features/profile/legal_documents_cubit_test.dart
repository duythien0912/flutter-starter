import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/profile/data/datasources/mock_legal_documents_remote_datasource.dart';
import 'package:app_starter/features/profile/data/repositories/legal_documents_repository_impl.dart';
import 'package:app_starter/features/profile/domain/usecases/get_legal_documents_usecase.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_cubit.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_state.dart';

void main() {
  group('Given the mock legal documents API, when the cubit is created,', () {
    late LegalDocumentsCubit cubit;

    setUp(() async {
      cubit = LegalDocumentsCubit(
        getLegalDocumentsUseCase: GetLegalDocumentsUseCase(
          LegalDocumentsRepositoryImpl(
            remoteDataSource: const MockLegalDocumentsRemoteDataSource(),
          ),
        ),
      );
      await cubit.stream.firstWhere((s) => s is LegalDocumentsLoaded);
    });

    tearDown(() => cubit.close());

    test('then the terms and the privacy policy are loaded.', () {
      final state = cubit.state as LegalDocumentsLoaded;
      expect(
        state.documents.map((d) => d.slug),
        ['terms-of-use', 'privacy-policy'],
      );
    });
  });
}
