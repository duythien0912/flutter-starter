import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';

class FirebaseMessagingService {
  FirebaseMessagingService._();

  static final FirebaseMessagingService instance = FirebaseMessagingService._();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> Function(String? path, Object? extra)?
      _handleNotificationDeepLink;
  Future<void> Function()? _syncToken;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'app_notifications',
    'Notifications',
    description: 'Push notifications',
    importance: Importance.high,
  );

  Future<void> initialize({
    required Future<void> Function() onNotificationReceived,
    required Future<void> Function(String? path, Object? extra)
        handleNotificationDeepLink,
    required Future<void> Function(String token) onTokenRefreshed,
    Future<void> Function()? syncToken,
  }) async {
    _handleNotificationDeepLink = handleNotificationDeepLink;
    _syncToken = syncToken;

    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();
    _onTokenRefreshSub?.cancel();

    await _initLocalNotifications();

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );

    _onMessageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      logRemoteMessage('foreground', message);
      unawaited(onNotificationReceived());
      unawaited(_showLocalNotification(message));
    });

    _onMessageOpenedSub =
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      logRemoteMessage('opened from background', message);
      final String? path = _extractPath(message);
      unawaited(handleNotificationDeepLink(path, message.data));
    });

    _onTokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen(
      (String token) {
        if (kDebugMode) {
          debugPrint('[FirebaseMessagingService] token refreshed: $token');
        }
        unawaited(onTokenRefreshed(token));
      },
    );

    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      logRemoteMessage('opened from terminated', initialMessage);
      final String? path = _extractPath(initialMessage);
      await handleNotificationDeepLink(path, initialMessage.data);
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    _debugLog(
      'local notification tapped',
      _decodedJson(response.payload),
    );
    if (response.payload == null || response.payload!.isEmpty) {
      _handleNotificationDeepLink?.call(null, null);
      return;
    }
    try {
      final data = jsonDecode(response.payload ?? '') as Map<String, dynamic>;
      final path = _extractPathFromData(data);
      _handleNotificationDeepLink?.call(path, data);
    } catch (_) {
      _handleNotificationDeepLink?.call(null, null);
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final imageUrl = imageUrlFromData(message.data);

    final androidImg = notification.android?.imageUrl ?? imageUrl;
    final iosImg = notification.apple?.imageUrl ?? imageUrl;

    final String? imagePath = await _downloadNotificationImage(
      Platform.isAndroid ? androidImg : iosImg,
    );

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: imagePath != null
          ? BigPictureStyleInformation(
              FilePathAndroidBitmap(imagePath),
              contentTitle: notification.title,
              summaryText: notification.body,
            )
          : null,
    );
    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      attachments: imagePath != null
          ? <DarwinNotificationAttachment>[
              DarwinNotificationAttachment(imagePath),
            ]
          : null,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final notiId = int.tryParse(
      message.data['notification_id']?.toString() ??
          message.data['notificationId']?.toString() ??
          '',
    );

    await _localNotifications.show(
      notiId ?? message.hashCode,
      notification.title,
      notification.body,
      details,
      payload: jsonEncode(message.data),
    );
  }

  Future<String?> _downloadNotificationImage(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final Uri uri = Uri.parse(url);
      final HttpClient client = HttpClient();
      try {
        final HttpClientRequest request =
            await client.getUrl(uri).timeout(const Duration(seconds: 10));
        final HttpClientResponse response =
            await request.close().timeout(const Duration(seconds: 10));
        if (response.statusCode != HttpStatus.ok) return null;

        final Uint8List bytes =
            await consolidateHttpClientResponseBytes(response);
        final Directory dir = await getTemporaryDirectory();

        const Set<String> supportedExts = {
          '.png',
          '.jpg',
          '.jpeg',
        };
        final String path = uri.path.toLowerCase();
        final int dotIndex = path.lastIndexOf('.');
        final String parsedExt = dotIndex == -1 ? '' : path.substring(dotIndex);
        final String ext =
            supportedExts.contains(parsedExt) ? parsedExt : '.jpg';
        final File file = File(
          '${dir.path}/notification_${DateTime.now().millisecondsSinceEpoch}$ext',
        );
        await file.writeAsBytes(bytes);
        return file.path;
      } finally {
        client.close();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirebaseMessagingService] image download failed: $e');
      }
      return null;
    }
  }

  Future<void> syncTokenOnResume() async => _syncToken?.call();

  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onMessageOpenedSub?.cancel();
    await _onTokenRefreshSub?.cancel();
    _handleNotificationDeepLink = null;
    _syncToken = null;
  }

  /// Debug builds only: the whole push — notification, data, ids — as one
  static void logRemoteMessage(String source, RemoteMessage message) {
    if (!kDebugMode) return;
    final map = message.toMap();
    final data = map['data'];
    if (data is Map) {
      map['data'] = {
        for (final entry in data.entries) entry.key: _decodedJson(entry.value),
      };
    }
    _debugLog('push ($source)', map);
  }

  static Object? _decodedJson(Object? value) {
    if (value is! String) return value;
    final trimmed = value.trim();
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return value;
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return value;
    }
  }

  static void _debugLog(String title, Object? payload) {
    if (!kDebugMode) return;
    String text;
    try {
      text = JsonEncoder.withIndent('  ', (Object? o) => o.toString())
          .convert(payload);
    } catch (_) {
      text = payload.toString();
    }
    developer.log(text, name: 'FCM $title');
  }

  String? _extractPath(RemoteMessage message) {
    return _extractPathFromData(message.data);
  }

  static int? extractMessageId(Object? data) {
    if (data is! Map) return null;
    final Object? raw = data['notification_id'] ??
        data['notificationId'] ??
        data['message_id'] ??
        data['messageId'];

    return int.tryParse(raw.toString());
  }

  /// FCM data values are strings, so nested objects arrive as JSON text.
  static String? imageUrlFromData(Map<String, dynamic> data) {
    final Object? image = _parseNavigation(data['fcm_options'])['image'] ??
        data['image_url'] ??
        _parseNavigation(data['navigation'])['image'];
    final String? url = image?.toString();
    return url == null || url.isEmpty ? null : url;
  }

  static Map<String, dynamic> _parseNavigation(dynamic nav) {
    if (nav is Map<String, dynamic>) return nav;
    if (nav is String && nav.isNotEmpty) {
      try {
        final decoded = jsonDecode(nav);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return const <String, dynamic>{};
      }
    }
    return const <String, dynamic>{};
  }

  String? _extractPathFromData(Map<String, dynamic> data) {
    final Map<String, dynamic> nav = _parseNavigation(data['navigation']);

    final String? deepLink = data['deep_link']?.toString() ??
        data['deeplink']?.toString() ??
        nav['deep_link']?.toString() ??
        nav['deeplink']?.toString();
    if (deepLink != null && deepLink.isNotEmpty) return deepLink;

    return externalLinkFromData(data);
  }

  /// The push's external link, top level or inside `navigation`.
  static String? externalLinkFromData(Map<String, dynamic> data) {
    final Map<String, dynamic> nav = _parseNavigation(data['navigation']);
    final String? externalLink = data['external_link']?.toString() ??
        data['externallink']?.toString() ??
        nav['external_link']?.toString() ??
        nav['externallink']?.toString();
    return externalLink == null || externalLink.isEmpty ? null : externalLink;
  }
}
