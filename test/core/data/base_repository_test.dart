import 'package:app_starter/core/data/base_repository.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_network.dart';

/// A minimal repository. In a feature, this class lives in `lib/features/<name>/data/`
/// and the test below targets it instead.
class _ItemsRepository extends BaseRepository {
  _ItemsRepository(this._client);

  final CoreNetworkClient _client;

  Future<Either<Failure, List<String>>> getItemNames() {
    return handleRepositoryCall(() async {
      final response = await _client.get<Map<String, dynamic>>('/items');
      final items = response.data!['data'] as List;
      return [for (final item in items) (item as Map)['name'] as String];
    });
  }
}

void main() {
  late FakeHttpClientAdapter adapter;
  late _ItemsRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    repository = _ItemsRepository(buildFakeNetworkClient(adapter));
  });

  group('Given the API returns the items fixture,', () {
    test('when item names are requested, then both names arrive in order.',
        () async {
      adapter.onFixture('GET', '/items', 'items.json');

      final result = await repository.getItemNames();

      expect(
        result.fold((failure) => fail('Unexpected $failure'), (names) => names),
        ['First item', 'Second item'],
      );
    });
  });

  group('Given the API answers 400 with a message,', () {
    test(
        'when item names are requested, then it is a ServerFailure with that message.',
        () async {
      adapter.onJson('GET', '/items', {'message': 'Bad filter'}, status: 400);

      final result = await repository.getItemNames();

      expect(
        result.fold((failure) => failure, (_) => fail('Expected a failure')),
        isA<ServerFailure>()
            .having((failure) => failure.message, 'message', 'Bad filter'),
      );
    });
  });

  group('Given the API answers 500,', () {
    test('when item names are requested, then it is a ServerFailure.',
        () async {
      adapter.onJson('GET', '/items', {'message': 'boom'}, status: 500);

      final result = await repository.getItemNames();

      expect(
        result.fold((failure) => failure, (_) => fail('Expected a failure')),
        isA<ServerFailure>(),
      );
    });
  });
}
