import 'package:app_starter/shared/cubits/safe_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

class _CounterCubit extends SafeCubit<int> {
  _CounterCubit() : super(0);

  void increment() => emit(state + 1);
}

void main() {
  group('Given a counter cubit built on SafeCubit,', () {
    blocTest<_CounterCubit, int>(
      'when it increments twice, then it emits 1 and then 2.',
      build: _CounterCubit.new,
      act: (cubit) => cubit
        ..increment()
        ..increment(),
      expect: () => [1, 2],
    );

    blocTest<_CounterCubit, int>(
      'when it increments after it was closed, then it emits nothing.',
      build: _CounterCubit.new,
      act: (cubit) async {
        await cubit.close();
        cubit.increment();
      },
      expect: () => <int>[],
    );
  });
}
