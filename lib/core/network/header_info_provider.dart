import 'dart:io';

import '../storage/app_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';

class HeaderInfoProvider {
  static const _installIdKey = 'x_install_id';
  static const _uuid = Uuid();

  static const _userAgentProduct = 'app-starter';

  static String _installId = '';
  static String _sessionId = '';
  static String _platform = '';
  static String _osVersion = '';
  static String _userAgent = '';

  static Future<void> initialize() async {
    _platform = Platform.operatingSystem;
    _osVersion = Platform.operatingSystemVersion;
    _sessionId = _uuid.v4();
    _userAgent = _buildUserAgent();

    try {
      _installId = await appSecureStorage.read(key: _installIdKey) ?? '';
      if (_installId.isEmpty) {
        _installId = _uuid.v4();
        await appSecureStorage.write(key: _installIdKey, value: _installId);
      }
    } catch (_) {
      _installId = _uuid.v4();
    }
  }

  static String get installId => _installId;

  static Map<String, String> get headers => {
        'x-mobile-version': AppConstants.appVersion ?? '',
        'x-build-number': AppConstants.buildNumber ?? '',
        'x-platform': _platform,
        'x-os-version': _osVersion,
        'x-install-id': _installId,
        'x-session-id': _sessionId,
        'user-agent': _userAgent,
      };

  static String get userAgent => _userAgent;

  static String generateRequestId() => _uuid.v4();

  static String _buildUserAgent() {
    final version = AppConstants.fullVersion ?? '';
    final platform = _platformLabel();
    final osVersion = _cleanOsVersion(_osVersion);
    return '$_userAgentProduct/$version ($platform; $osVersion)';
  }

  static String _platformLabel() {
    if (Platform.isIOS) return 'iOS';
    if (Platform.isAndroid) return 'Android';
    return _platform;
  }

  static String _cleanOsVersion(String raw) {
    final match = RegExp(r'\d+(?:\.\d+)*').firstMatch(raw);
    return match?.group(0) ?? raw;
  }
}
