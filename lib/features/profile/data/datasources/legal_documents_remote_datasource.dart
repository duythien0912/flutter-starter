import 'package:app_starter/l10n/app_localizations.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/core_network_client.dart';
import '../models/legal_document_model.dart';

abstract class LegalDocumentsRemoteDataSource {
  /// GET /legal-documents
  Future<LegalDocumentsResponseModel> getLegalDocuments();
}

class LegalDocumentsRemoteDataSourceImpl
    implements LegalDocumentsRemoteDataSource {
  final CoreNetworkClient networkClient;
  final AppLocalizations Function()? getLocalizations;

  LegalDocumentsRemoteDataSourceImpl({
    required this.networkClient,
    this.getLocalizations,
  });

  @override
  Future<LegalDocumentsResponseModel> getLegalDocuments() async {
    try {
      final response = await networkClient.get(
        '/legal-documents',
        queryParameters: {
          'pagination[pageSize]': 100,
          'pagination[page]': 1,
        },
        maxAge: const Duration(hours: 1),
      );
      CoreNetworkClient.ensureSuccess(response);

      return LegalDocumentsResponseModel.fromJson(response.data);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(
        getLocalizations?.call().errorServerError ??
            'Failed to load legal documents.',
      );
    }
  }
}
