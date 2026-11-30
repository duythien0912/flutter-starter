import 'dart:io' show Platform;

import 'package:restart_app/restart_app.dart';

abstract class AppRestarter {
  bool get canRestart;

  Future<bool> restart();
}

class PlatformAppRestarter implements AppRestarter {
  const PlatformAppRestarter();

  @override
  bool get canRestart => Platform.isAndroid;

  @override
  Future<bool> restart() async {
    if (!canRestart) return false;

    final result = await Restart.restartApp(mode: RestartMode.process);
    return result.success;
  }
}
