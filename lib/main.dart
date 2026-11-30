import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:inspire_blur/inspire_blur.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/app.dart';
import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/constants/app_constants.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/network/header_info_provider.dart';
import 'package:app_starter/core/services/app_check_service.dart';
import 'package:app_starter/core/services/firebase_messaging_service.dart';
import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';
import 'package:app_starter/core/services/sentry_config.dart';
import 'package:app_starter/core/services/ume_debug_kit.dart';

final Logger logger = Logger();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  FirebaseMessagingService.logRemoteMessage('background', message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(Inspire.warmUp());

  const environment = String.fromEnvironment('ENV', defaultValue: '');
  EnvironmentManager.initialize(environment.isEmpty ? null : environment);

  await SentryConfig.initialize(() async {
    await _initializeApp();
  });
}

Future<void> _initializeApp() async {
  PaintingBinding.instance.imageCache.maximumSizeBytes = 100 * 1024 * 1024;
  PaintingBinding.instance.imageCache.maximumSize = 200;

  FlutterNativeSplash.preserve(widgetsBinding: WidgetsBinding.instance);

  logger.i('Environment: ${EnvironmentManager.currentEnvironment.displayName}');
  logger.i('API: ${EnvironmentManager.config.apiBaseUrl}');

  await AppConstants.initialize();

  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  } on PlatformException {
    logger.w('Could not set orientation');
  } catch (e) {
    logger.w('Could not set orientation $e');
  }

  await setupDependencyInjection();
  await HeaderInfoProvider.initialize();
  await getIt.allReady();
  logger.i('Dependency Injection initialized');

  try {
    await Firebase.initializeApp();
    logger.i('Firebase initialized');

    await getIt<AppCheckService>().initialize();

    await getIt<RemoteConfigService>().initialize();
    logger.i('Remote Config initialized');

    getIt<RemoteStringsService>().initialize();
    logger.i('Remote Strings initialized');

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    logger.i('FCM background handler registered');
  } catch (e) {
    // Firebase is optional: the app keeps starting without it.
    logger.e('Firebase initialization failed', error: e);
  }

  FlutterError.onError = (FlutterErrorDetails details) {
    logger.e('Flutter Error',
        error: details.exception, stackTrace: details.stack);
    SentryConfig.captureException(
      details.exception,
      stackTrace: details.stack,
      hint: 'FlutterError',
    );
  };

  runApp(UmeDebugKit.wrap(const App()));
  WidgetsBinding.instance
      .addPostFrameCallback((_) => FlutterNativeSplash.remove());
}
