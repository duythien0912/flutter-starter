import '../../domain/entities/legal_document.dart';

class LegalDocumentModel {
  final int id;
  final String name;
  final String slug;

  const LegalDocumentModel({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory LegalDocumentModel.fromJson(Map<String, dynamic> json) {
    return LegalDocumentModel(
      id: json['id'] as int,
      name: json['name'] as String,
      slug: json['slug'] as String,
    );
  }

  LegalDocument toEntity() => LegalDocument(id: id, name: name, slug: slug);
}

class LegalDocumentsResponseModel {
  final List<LegalDocumentModel> documents;

  const LegalDocumentsResponseModel({required this.documents});

  factory LegalDocumentsResponseModel.fromJson(Map<String, dynamic> json) {
    final outerData = json['data'];
    final dataList =
        outerData is Map<String, dynamic> ? outerData['data'] as List? : null;

    return LegalDocumentsResponseModel(
      documents: dataList is List
          ? dataList
              .map(
                  (e) => LegalDocumentModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }

  List<LegalDocument> toEntities() =>
      documents.map((e) => e.toEntity()).toList();
}
