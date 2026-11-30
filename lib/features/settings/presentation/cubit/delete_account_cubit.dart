import 'package:equatable/equatable.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';

import '../../domain/usecases/close_account_usecase.dart';

sealed class DeleteAccountState extends Equatable {
  const DeleteAccountState();

  @override
  List<Object?> get props => [];
}

class DeleteAccountIdle extends DeleteAccountState {
  const DeleteAccountIdle();
}

class DeleteAccountInProgress extends DeleteAccountState {
  const DeleteAccountInProgress();
}

class DeleteAccountSuccess extends DeleteAccountState {
  const DeleteAccountSuccess();
}

class DeleteAccountFailure extends DeleteAccountState {
  const DeleteAccountFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class DeleteAccountCubit extends SafeCubit<DeleteAccountState> {
  DeleteAccountCubit({required CloseAccountUseCase closeAccountUseCase})
      : _closeAccountUseCase = closeAccountUseCase,
        super(const DeleteAccountIdle());

  final CloseAccountUseCase _closeAccountUseCase;

  Future<void> submit(String message) async {
    if (state is DeleteAccountInProgress) return;
    emit(const DeleteAccountInProgress());
    final result = await _closeAccountUseCase(message.trim());
    result.fold(
      (failure) => emit(DeleteAccountFailure(failure.message)),
      (_) => emit(const DeleteAccountSuccess()),
    );
  }
}
