import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/features/app_update/data/datasources/app_update_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingFetchRemoteConfig implements RemoteConfigService {
  final values = <String, String>{
    keyMinVersionAndroid: '2.0.0',
    keyMinVersionIos: '3.0.0',
    keyStoreUrlAndroid: 'https://play.example.com',
    keyStoreUrlIos: 'https://apps.example.com',
  };

  @override
  Future<bool> fetchAndActivate() async => throw Exception('offline');

  @override
  String getString(String key) => values[key] ?? '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Given Remote Config holds activated values but the fetch fails,', () {
    late FirebaseAppUpdateRemoteDatasource datasource;

    setUp(() {
      datasource = FirebaseAppUpdateRemoteDatasource(
        _ThrowingFetchRemoteConfig(),
      );
    });

    test('when the update config is read, then the call succeeds.', () async {
      final result = await datasource.getUpdateConfig();

      expect(result.isRight(), isTrue);
    });

    test(
        'when the update config is read, '
        'then the Android minimum version is the activated one.', () async {
      final result = await datasource.getUpdateConfig();

      expect(
        result.fold((_) => null, (c) => c.minimumVersionAndroid),
        '2.0.0',
      );
    });

    test(
        'when the update config is read, '
        'then the iOS store url is the activated one.', () async {
      final result = await datasource.getUpdateConfig();

      expect(
        result.fold((_) => null, (c) => c.storeUrlIos),
        'https://apps.example.com',
      );
    });
  });
}
