import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/services/remote_config_service.dart';

/// Stands in for the Firebase plugin. Only the members
/// [RemoteConfigService] actually touches are implemented — anything else
/// throws, so an accidental new dependency shows up as a test failure rather
/// than silently passing.
class _FakeFirebaseRemoteConfig extends Fake implements FirebaseRemoteConfig {
  _FakeFirebaseRemoteConfig({
    this.setupError,
    this.fetchError,
    this.fetchGate,
    this.activated = true,
  });

  /// Thrown from [setDefaults] to model a plugin/setup failure.
  Object? setupError;

  /// Thrown from [fetchAndActivate] to model a network failure.
  Object? fetchError;

  /// When set, [fetchAndActivate] parks on this completer — used to model a
  /// fetch that outlives its timeout.
  Completer<void>? fetchGate;

  bool activated;
  int fetchCalls = 0;

  final _configUpdates = StreamController<RemoteConfigUpdate>.broadcast();

  @override
  Future<void> setConfigSettings(RemoteConfigSettings settings) async {}

  @override
  Future<void> setDefaults(Map<String, dynamic> defaults) async {
    if (setupError != null) throw setupError!;
  }

  @override
  Stream<RemoteConfigUpdate> get onConfigUpdated => _configUpdates.stream;

  @override
  Future<bool> fetchAndActivate() async {
    fetchCalls++;
    if (fetchGate != null) await fetchGate!.future;
    if (fetchError != null) throw fetchError!;
    return activated;
  }

  @override
  String getString(String key) => '';
}

/// Resolves to true if [future] settles within [window], false if it hangs.
/// A bare `await` on a stuck `ready` would hang the whole suite instead of
/// failing, which is exactly the production symptom under test.
Future<bool> _settles(
  Future<void> future, [
  Duration window = const Duration(milliseconds: 200),
]) {
  return future.then((_) => true).timeout(window, onTimeout: () => false);
}

void main() {
  group('RemoteConfigService.ready', () {
    test('completes once the bootstrap fetch activates', () async {
      final remoteConfig = _FakeFirebaseRemoteConfig();
      final service = RemoteConfigService(remoteConfig, AppEventBus());

      await service.initialize();

      expect(await _settles(service.ready), isTrue);
      expect(remoteConfig.fetchCalls, 1);
    });

    test(
        'completes when the bootstrap fetch fails, so callers fall back to '
        'cached values instead of hanging', () async {
      final service = RemoteConfigService(
        _FakeFirebaseRemoteConfig(fetchError: Exception('offline')),
        AppEventBus(),
      );

      await service.initialize();

      expect(await _settles(service.ready), isTrue);
    });

    test('completes when the bootstrap fetch outlives its timeout', () async {
      final gate = Completer<void>();
      addTearDown(gate.complete);
      final service = RemoteConfigService(
        _FakeFirebaseRemoteConfig(fetchGate: gate),
        AppEventBus(),
      );

      await service.initialize(
        fetchTimeout: const Duration(milliseconds: 20),
      );

      expect(await _settles(service.ready), isTrue);
    });

    test(
        'completes when setup throws before the fetch is ever started — a '
        'stranded `ready` would stop force update from running at all',
        () async {
      final service = RemoteConfigService(
        _FakeFirebaseRemoteConfig(setupError: Exception('plugin failure')),
        AppEventBus(),
      );

      await expectLater(service.initialize(), throwsException);

      expect(await _settles(service.ready), isTrue);
    });
  });

  group('RemoteConfigService.fetchAndActivate', () {
    test('fires RemoteConfigUpdatedEvent only when values actually changed',
        () async {
      final bus = AppEventBus();
      final events = <RemoteConfigUpdatedEvent>[];
      final sub = bus.on<RemoteConfigUpdatedEvent>().listen(events.add);
      addTearDown(sub.cancel);

      final remoteConfig = _FakeFirebaseRemoteConfig(activated: false);
      final service = RemoteConfigService(remoteConfig, bus);
      await service.initialize();
      await service.ready;

      expect(await service.fetchAndActivate(), isFalse);

      remoteConfig.activated = true;
      expect(await service.fetchAndActivate(), isTrue);

      // The event is fired by the onConfigUpdated listener, not by a direct
      // call — a manual refresh must not masquerade as a server push.
      expect(events, isEmpty);
    });

    test('onActivated fires for every activation, direct calls included',
        () async {
      final remoteConfig = _FakeFirebaseRemoteConfig(activated: false);
      final service = RemoteConfigService(remoteConfig, AppEventBus());
      var activations = 0;
      final sub = service.onActivated.listen((_) => activations++);
      addTearDown(sub.cancel);
      await service.initialize();
      await service.ready;

      await service.fetchAndActivate();
      await pumpEventQueue();
      expect(activations, 0, reason: 'nothing new activated');

      remoteConfig.activated = true;
      await service.fetchAndActivate();
      await pumpEventQueue();
      expect(activations, 1);
    });
  });

  group('RemoteConfigService.unavailable (Firebase never initialized)', () {
    test('is ready at once and serves the compile-time defaults', () async {
      final service = RemoteConfigService.unavailable(AppEventBus());

      expect(await _settles(service.ready), isTrue);
      expect(service.getString(keyMinVersionAndroid), '1.0.0');
      expect(service.getString(keyShorebirdPatchConfig),
          shorebirdPatchConfigDefault);
      expect(service.getString('remote_strings_vi'), '');
      expect(service.getString('not_a_key'), '');
    });

    test('fetches, signals and initialize are no-ops', () async {
      final service = RemoteConfigService.unavailable(AppEventBus());
      var activations = 0;
      final sub = service.onActivated.listen((_) => activations++);
      addTearDown(sub.cancel);

      await service.initialize();
      expect(await service.fetchAndActivate(), isFalse);
      await service.setUserSignal('u-1');
      await pumpEventQueue();
      expect(activations, 0);
    });
  });
}
