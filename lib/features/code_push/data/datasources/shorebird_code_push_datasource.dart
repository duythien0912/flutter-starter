import 'package:shorebird_code_push/shorebird_code_push.dart';

abstract class ShorebirdCodePushDatasource {
  bool get isAvailable;
  Future<UpdateStatus> checkForUpdate();
  Future<Patch?> readCurrentPatch();
  Future<Patch?> readNextPatch();
  Future<void> update();
}

class ShorebirdCodePushDatasourceImpl implements ShorebirdCodePushDatasource {
  ShorebirdCodePushDatasourceImpl(this._updater);

  final ShorebirdUpdater _updater;

  @override
  bool get isAvailable => _updater.isAvailable;

  @override
  Future<UpdateStatus> checkForUpdate() => _updater.checkForUpdate();

  @override
  Future<Patch?> readCurrentPatch() => _updater.readCurrentPatch();

  @override
  Future<Patch?> readNextPatch() => _updater.readNextPatch();

  @override
  Future<void> update() => _updater.update();
}
