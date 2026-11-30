import '../models/legal_document_model.dart';
import 'legal_documents_remote_datasource.dart';

class MockLegalDocumentsRemoteDataSource
    implements LegalDocumentsRemoteDataSource {
  const MockLegalDocumentsRemoteDataSource();

  @override
  Future<LegalDocumentsResponseModel> getLegalDocuments() async {
    return const LegalDocumentsResponseModel(
      documents: [
        LegalDocumentModel(id: 1, name: 'Terms of use', slug: 'terms-of-use'),
        LegalDocumentModel(
          id: 2,
          name: 'Privacy policy',
          slug: 'privacy-policy',
        ),
      ],
    );
  }
}
