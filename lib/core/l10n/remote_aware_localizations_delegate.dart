import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';
import 'package:app_starter/l10n/app_localizations.dart';

class RemoteAwareLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  final RemoteStringsService remoteStrings;
  final int revision;

  RemoteAwareLocalizationsDelegate(this.remoteStrings)
      : revision = remoteStrings.revision;

  @override
  bool isSupported(Locale locale) => ['en', 'vi'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(remoteStrings.lookup(locale));

  @override
  bool shouldReload(covariant RemoteAwareLocalizationsDelegate old) =>
      old.remoteStrings != remoteStrings || old.revision != revision;
}
