import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';

import '../events/app_event_bus.dart';

const keyMinVersionAndroid = 'force_update_minimum_version_android';
const keyMinVersionIos = 'force_update_minimum_version_ios';
const keyStoreUrlAndroid = 'force_update_store_url_android';
const keyStoreUrlIos = 'force_update_store_url_ios';
const keyShorebirdPatchConfig = 'shorebird_patch_config';
const shorebirdPatchConfigDefault = '{"severity":"silent","min_patch":0}';

// `unavailable()` stands in when Firebase never initialized, serving the compile-time defaults.
class RemoteConfigService {
  final FirebaseRemoteConfig? _remoteConfig;
  final AppEventBus _eventBus;
  bool _initialized = false;
  final Completer<void> _readyCompleter = Completer<void>();
  final StreamController<void> _activated = StreamController<void>.broadcast();

  static const Map<String, Object> _defaultValues = {
    keyMinVersionIos: '1.0.0',
    keyMinVersionAndroid: '1.0.0',
    keyStoreUrlIos: '',
    keyStoreUrlAndroid: '',
    keyShorebirdPatchConfig: shorebirdPatchConfigDefault,
    'remote_strings_vi': '',
    'remote_strings_en': '',
  };

  RemoteConfigService(FirebaseRemoteConfig remoteConfig, this._eventBus)
      : _remoteConfig = remoteConfig;

  RemoteConfigService.unavailable(this._eventBus) : _remoteConfig = null {
    _initialized = true;
    _markReady();
  }

  // Resolves once RC activated at least once (fetched or from on-device cache).
  Future<void> get ready => _readyCompleter.future;

  // Fires after any activation through this service, unlike RemoteConfigUpdatedEvent (server pushes only).
  Stream<void> get onActivated => _activated.stream;

  Future<void> initialize({
    Duration fetchTimeout = const Duration(seconds: 10),
    Duration minimumFetchInterval = const Duration(minutes: 10),
    Map<String, dynamic> defaults = const {},
  }) async {
    if (_initialized) return;
    _initialized = true;
    final remoteConfig = _remoteConfig!; // unavailable() is born initialized

    try {
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: fetchTimeout,
          minimumFetchInterval: minimumFetchInterval,
        ),
      );
      await remoteConfig.setDefaults({..._defaultValues, ...defaults});

      remoteConfig.onConfigUpdated.listen((_) async {
        final activated = await fetchAndActivate();
        if (activated) _eventBus.fire(const RemoteConfigUpdatedEvent());
      });

      // Not awaited: bootstrap callers gate on `ready` instead.
      unawaited(_bootstrapFetch(fetchTimeout));
    } catch (_) {
      // Release awaiters against the defaults rather than stranding every RC-gated flow.
      _markReady();
      rethrow;
    }
  }

  Future<void> _bootstrapFetch(Duration timeout) async {
    try {
      await fetchAndActivate().timeout(timeout);
    } catch (_) {
      _markReady();
    }
  }

  Future<bool> fetchAndActivate() async {
    final remoteConfig = _remoteConfig;
    if (remoteConfig == null) return false;
    final activated = await remoteConfig.fetchAndActivate();
    _markReady();
    if (activated) _activated.add(null);
    return activated;
  }

  // Fetches past minimumFetchInterval: a new signal does not expire cached values.
  Future<void> setUserSignal(String? userId) async {
    final remoteConfig = _remoteConfig;
    if (remoteConfig == null) return;
    await remoteConfig.setCustomSignals({'userId': userId});
    final settings = remoteConfig.settings;
    await remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: settings.fetchTimeout,
      minimumFetchInterval: Duration.zero,
    ));
    try {
      await fetchAndActivate();
    } finally {
      await remoteConfig.setConfigSettings(settings);
    }
  }

  void _markReady() {
    if (!_readyCompleter.isCompleted) _readyCompleter.complete();
  }

  String getString(String key) =>
      _remoteConfig?.getString(key) ?? '${_defaultValues[key] ?? ''}';

  bool getBool(String key) =>
      _remoteConfig?.getBool(key) ?? _defaultValues[key] == true;
}
