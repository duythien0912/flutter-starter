import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:ume2_core/ume2_core.dart';
import 'package:ume2_kit_device/ume2_kit_device.dart';
import 'package:ume2_kit_dio/ume2_kit_dio.dart';

import '../config/environment_config.dart';

// UME in-app debug panel (Device Info + Dio Inspector), dev and UAT only. Shake toggles the floating button.
class UmeDebugKit {
  UmeDebugKit._();

  static Dio? _dio;
  static bool _registered = false;

  static bool get _enabled =>
      EnvironmentManager.isInitialized && !EnvironmentManager.isProduction;

  static void attachDio(Dio dio) {
    _dio = dio;
    if (_enabled) _register();
  }

  static Widget wrap(Widget app) {
    if (!_enabled) return app;
    _register();
    return _ShakeToToggleUme(child: app);
  }

  static void _register() {
    if (_registered) return;
    _registered = true;
    PluginManager.instance.register(DeviceInfo());
    final dio = _dio;
    if (dio != null) PluginManager.instance.register(DioInspector(dio: dio));
  }
}

class _ShakeToToggleUme extends StatefulWidget {
  const _ShakeToToggleUme({required this.child});

  final Widget child;

  @override
  State<_ShakeToToggleUme> createState() => _ShakeToToggleUmeState();
}

class _ShakeToToggleUmeState extends State<_ShakeToToggleUme> {
  // Includes gravity, so the phone at rest reads about 1 g.
  static const _shakeThresholdG = 2.7;
  static const _cooldown = Duration(seconds: 1);

  StreamSubscription<AccelerometerEvent>? _subscription;
  DateTime _lastToggle = DateTime.fromMillisecondsSinceEpoch(0);
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _subscription = accelerometerEventStream().listen(
      _onAccelerometer,
      // No accelerometer on this device: the debug button stays hidden.
      onError: (Object e) => debugPrint('UME shake listener stopped: $e'),
      cancelOnError: true,
    );
  }

  void _onAccelerometer(AccelerometerEvent e) {
    final g = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z) / 9.80665;
    if (g < _shakeThresholdG) return;
    final now = DateTime.now();
    if (now.difference(_lastToggle) < _cooldown) return;
    _lastToggle = now;
    setState(() => _visible = !_visible);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      UMEWidget(enable: _visible, child: widget.child);
}
