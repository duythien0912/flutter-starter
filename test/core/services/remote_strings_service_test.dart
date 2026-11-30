import 'dart:async';
import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/l10n/remote_aware_localizations_delegate.dart';
import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';

/// Stands in for the Firebase plugin. [values] is what is currently
/// activated; [bootstrapGate] parks the first (bootstrap) fetch until the
/// test releases it, later fetches return at once with [activated].
class _FakeFirebaseRemoteConfig extends Fake implements FirebaseRemoteConfig {
  final Map<String, String> values = {};
  final Completer<void> bootstrapGate = Completer<void>();
  bool activated = true;
  int fetchCalls = 0;
  Map<String, Object?> customSignals = {};
  final List<Duration> intervals = [];
  RemoteConfigSettings _settings = RemoteConfigSettings(
    fetchTimeout: const Duration(seconds: 10),
    minimumFetchInterval: const Duration(minutes: 10),
  );
  final _configUpdates = StreamController<RemoteConfigUpdate>.broadcast();

  @override
  Future<void> setConfigSettings(RemoteConfigSettings settings) async {
    _settings = settings;
    intervals.add(settings.minimumFetchInterval);
  }

  @override
  RemoteConfigSettings get settings => _settings;

  @override
  Future<void> setDefaults(Map<String, dynamic> defaults) async {}

  @override
  Future<void> setCustomSignals(Map<String, Object?> signals) async {
    customSignals = signals;
  }

  @override
  Stream<RemoteConfigUpdate> get onConfigUpdated => _configUpdates.stream;

  @override
  Future<bool> fetchAndActivate() async {
    if (fetchCalls++ == 0) await bootstrapGate.future;
    return activated;
  }

  @override
  String getString(String key) => values[key] ?? '';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeFirebaseRemoteConfig firebase;
  late RemoteConfigService remoteConfig;
  late RemoteStringsService service;
  late int notifications;

  setUp(() async {
    firebase = _FakeFirebaseRemoteConfig();
    remoteConfig = RemoteConfigService(firebase, AppEventBus());
    await remoteConfig.initialize();
    service = RemoteStringsService(remoteConfig);
    notifications = 0;
    service.addListener(() => notifications++);
  });

  tearDown(() {
    service.dispose();
    if (!firebase.bootstrapGate.isCompleted) firebase.bootstrapGate.complete();
  });

  /// Lets the bootstrap fetch finish so later fetches are the ones under test.
  Future<void> settleBootstrap() async {
    firebase.bootstrapGate.complete();
    await remoteConfig.ready;
    await pumpEventQueue();
  }

  test(
      'initialize reads the already-activated values without waiting for '
      'the fetch', () {
    firebase.values['remote_strings_vi'] = jsonEncode({'appTitle': 'App VN'});

    service.initialize();

    expect(service.getOverrides('vi'), {'appTitle': 'App VN'});
    expect(service.getOverrides('en'), isEmpty);
    expect(service.revision, 1);
    expect(notifications, 1);
  });

  test('re-reads once the bootstrap fetch settles', () async {
    service.initialize();
    expect(service.getOverrides('en'), isEmpty);

    firebase.values['remote_strings_en'] = jsonEncode({'home': 'Start'});
    await settleBootstrap();

    expect(service.getOverrides('en'), {'home': 'Start'});
    expect(notifications, 1);
  });

  test(
      're-reads after any activation through RemoteConfigService, such as '
      'the force-update check on resume', () async {
    service.initialize();
    await settleBootstrap();

    firebase.values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'});
    await remoteConfig.fetchAndActivate();
    await pumpEventQueue();

    expect(service.getOverrides('vi'), {'home': 'Nhà'});
    expect(service.revision, 1);
  });

  test('a fetch that activates nothing new does not re-read', () async {
    service.initialize();
    await settleBootstrap();

    firebase
      ..values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'})
      ..activated = false;
    await remoteConfig.fetchAndActivate();
    await pumpEventQueue();

    expect(service.getOverrides('vi'), isEmpty);
    expect(notifications, 0);
  });

  test('re-reads after a userId signal change', () async {
    service.initialize();
    await settleBootstrap();

    firebase.values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'});
    await remoteConfig.setUserSignal('u-1');
    await pumpEventQueue();

    expect(firebase.customSignals, {'userId': 'u-1'});
    expect(firebase.intervals.skip(1),
        [Duration.zero, const Duration(minutes: 10)],
        reason: 'fetches past the interval, then restores it');
    expect(service.getOverrides('vi'), {'home': 'Nhà'});
  });

  test('re-reads on app resume, catching activations made outside the service',
      () async {
    service.initialize();
    await settleBootstrap();

    firebase.values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'});
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    expect(service.getOverrides('vi'), {'home': 'Nhà'});
  });

  test('repeated reads with the same values notify only once', () async {
    service.initialize();
    await settleBootstrap();

    firebase.values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'});
    await remoteConfig.fetchAndActivate();
    await remoteConfig.fetchAndActivate();
    await pumpEventQueue();

    expect(service.revision, 1);
    expect(notifications, 1);
  });

  test('malformed JSON is treated as no overrides', () {
    firebase.values['remote_strings_vi'] = '{not json';
    service.initialize();
    expect(service.getOverrides('vi'), isEmpty);
    expect(notifications, 0);
  });

  test(
      'lookup gives code outside the widget tree the same strings: override '
      'first, ARB value otherwise', () async {
    service.initialize();
    final arb = service.lookup(const Locale('vi')).errorGeneric;
    await settleBootstrap();

    firebase.values['remote_strings_vi'] =
        jsonEncode({'errorGeneric': 'Lỗi tải dữ liệu'});
    await remoteConfig.fetchAndActivate();
    await pumpEventQueue();

    final vi = service.lookup(const Locale('vi'));
    expect(vi.errorGeneric, 'Lỗi tải dữ liệu');
    expect(vi.errorNoInternet, isNotEmpty, reason: 'no override — ARB value');
    expect(service.lookup(const Locale('en')).errorGeneric,
        isNot('Lỗi tải dữ liệu'));
    expect(arb, isNot('Lỗi tải dữ liệu'));
  });

  group('RemoteAwareLocalizationsDelegate', () {
    test('applies overrides and falls back to the ARB value', () async {
      firebase.values['remote_strings_vi'] =
          jsonEncode({'appTitle': 'App remote'});
      service.initialize();

      final vi = await RemoteAwareLocalizationsDelegate(service)
          .load(const Locale('vi'));
      final en = await RemoteAwareLocalizationsDelegate(service)
          .load(const Locale('en'));

      expect(vi.appTitle, 'App remote');
      expect(en.appTitle, isNot('App remote'));
    });

    test('reloads only when the overrides changed', () async {
      service.initialize();
      await settleBootstrap();
      final first = RemoteAwareLocalizationsDelegate(service);

      expect(RemoteAwareLocalizationsDelegate(service).shouldReload(first),
          isFalse);

      firebase.values['remote_strings_vi'] = jsonEncode({'home': 'Nhà'});
      await remoteConfig.fetchAndActivate();
      await pumpEventQueue();

      expect(RemoteAwareLocalizationsDelegate(service).shouldReload(first),
          isTrue);
    });
  });
}
