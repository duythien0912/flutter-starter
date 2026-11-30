import 'package:app_starter/core/di/service_locator.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gives each test an empty [getIt]. Call once at the top of `main()`.
///
/// ```dart
/// void main() {
///   useCleanDi();
///   test('...', () {
///     registerFake<ItemsRepository>(FakeItemsRepository());
///   });
/// }
/// ```
void useCleanDi() {
  setUp(() async => getIt.reset());
  tearDown(() async => getIt.reset());
}

/// Registers [instance] as a singleton for [T], replacing any earlier one.
void registerFake<T extends Object>(T instance) {
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(instance);
}
