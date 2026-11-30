import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:app_starter/l10n/app_localizations.dart';

import '../l10n/remote_aware_app_localizations_en.dart';
import '../l10n/remote_aware_app_localizations_vi.dart';
import 'remote_config_service.dart';

const _keyVi = 'remote_strings_vi';
const _keyEn = 'remote_strings_en';

class RemoteStringsService extends ChangeNotifier {
  final RemoteConfigService _remoteConfig;

  Map<String, String> _vi = const {};
  Map<String, String> _en = const {};
  int _revision = 0;
  bool _initialized = false;
  StreamSubscription<void>? _activatedSub;
  AppLifecycleListener? _lifecycle;

  RemoteStringsService(this._remoteConfig);

  int get revision => _revision;

  void initialize() {
    if (_initialized) return;
    _initialized = true;
    _reload();
    unawaited(_remoteConfig.ready.then((_) => _reload()));
    _activatedSub = _remoteConfig.onActivated.listen((_) => _reload());
    _lifecycle = AppLifecycleListener(onResume: _reload);
  }

  Map<String, String> getOverrides(String languageCode) =>
      languageCode == 'vi' ? _vi : _en;

  AppLocalizations lookup(Locale locale) => switch (locale.languageCode) {
        'vi' => RemoteAwareAppLocalizationsVi(_vi),
        _ => RemoteAwareAppLocalizationsEn(_en),
      };

  void _reload() {
    final vi = _parse(_remoteConfig.getString(_keyVi));
    final en = _parse(_remoteConfig.getString(_keyEn));
    if (mapEquals(vi, _vi) && mapEquals(en, _en)) return;
    _vi = vi;
    _en = en;
    _revision++;
    notifyListeners();
  }

  Map<String, String> _parse(String raw) {
    if (raw.isEmpty) return const {};
    try {
      return Map<String, String>.from(json.decode(raw) as Map);
    } catch (_) {
      return const {};
    }
  }

  @override
  void dispose() {
    _activatedSub?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }
}
