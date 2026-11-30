import '../../../../core/services/remote_config_service.dart';
import '../../domain/entities/patch_config.dart';

abstract class PatchConfigRemoteDatasource {
  PatchConfig read();
}

class FirebasePatchConfigRemoteDatasource
    implements PatchConfigRemoteDatasource {
  FirebasePatchConfigRemoteDatasource(this._remoteConfig);

  final RemoteConfigService _remoteConfig;

  @override
  PatchConfig read() {
    final raw = _remoteConfig.getString(keyShorebirdPatchConfig);
    return PatchConfig.fromRawJson(raw);
  }
}
