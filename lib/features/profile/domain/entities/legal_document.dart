import 'package:equatable/equatable.dart';

class LegalDocument extends Equatable {
  final int id;
  final String name;
  final String slug;

  const LegalDocument({
    required this.id,
    required this.name,
    required this.slug,
  });

  String urlFor(String baseUrl) => '$baseUrl/$slug';

  @override
  List<Object?> get props => [id, name, slug];
}
