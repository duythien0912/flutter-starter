import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';

/// Opens [location] on top, unless a page already open shows it itself.
void pushOrOpenInPlace(BuildContext context, String location) {
  if (getIt.isRegistered<AppDeeplinkHandler>() &&
      getIt<AppDeeplinkHandler>().openInPlace(location)) {
    return;
  }
  context.push(location);
}
