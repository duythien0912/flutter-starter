import 'package:equatable/equatable.dart';
import '../../domain/entities/legal_document.dart';

abstract class LegalDocumentsState extends Equatable {
  const LegalDocumentsState();

  @override
  List<Object?> get props => [];
}

class LegalDocumentsInitial extends LegalDocumentsState {
  const LegalDocumentsInitial();
}

class LegalDocumentsLoading extends LegalDocumentsState {
  const LegalDocumentsLoading();
}

class LegalDocumentsLoaded extends LegalDocumentsState {
  final List<LegalDocument> documents;

  const LegalDocumentsLoaded(this.documents);

  @override
  List<Object?> get props => [documents];
}

class LegalDocumentsError extends LegalDocumentsState {
  final String message;

  const LegalDocumentsError(this.message);

  @override
  List<Object?> get props => [message];
}
