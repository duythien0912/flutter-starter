import 'package:flutter_bloc/flutter_bloc.dart';

abstract class SafeCubit<T> extends Cubit<T> {
  SafeCubit(super.initialState);

  @override
  void emit(T state) => safeEmit(state);

  void safeEmit(T state) {
    if (!isClosed) super.emit(state);
  }
}
