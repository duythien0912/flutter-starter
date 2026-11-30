import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/core_network_client.dart';
import '../../../../core/network/header_info_provider.dart';
import '../../../analytics/domain/constants/analytics_events.dart';
import '../../../analytics/domain/track.dart';
import '../../../analytics/domain/usecases/track_event_usecase.dart';
import '../../domain/constants/notification_constants.dart';
import '../../domain/entities/notification_message.dart';
import 'notification_datasource.dart';

class RemoteNotificationDatasource implements NotificationDatasource {
  RemoteNotificationDatasource({
    required CoreNetworkClient networkClient,
    required FlutterSecureStorage secureStorage,
    required TrackEventUseCase trackEvent,
    required AuthLocalDataSource localDataSource,
  })  : _networkClient = networkClient,
        _secureStorage = secureStorage,
        _trackEvent = trackEvent,
        _localDataSource = localDataSource;

  final CoreNetworkClient _networkClient;
  final FlutterSecureStorage _secureStorage;
  final TrackEventUseCase _trackEvent;
  final AuthLocalDataSource _localDataSource;

  static const int _pageSize = NotificationConstants.pageSize;
  static const String _lastSyncedTokenSignatureKey =
      'notification_last_synced_token_signature';

  /// Set once a notification_permission_result has been sent from this
  /// install; Android reports `denied` both before the first ask and after.
  static const String _permissionResultTrackedKey =
      'notification_permission_result_tracked';

  @override
  Future<bool> initialize() async {
    return true;
  }

  @override
  Future<bool> requestPermission() async {
    AuthorizationStatus? before;
    try {
      before = (await FirebaseMessaging.instance.getNotificationSettings())
          .authorizationStatus;
    } catch (_) {
      // Tracking-only read; fall back to the after-status below.
    }
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final after = settings.authorizationStatus;
    final bool granted = after == AuthorizationStatus.authorized ||
        after == AuthorizationStatus.provisional;

    // Fire-and-forget: storage reads must not delay the permission answer.
    unawaited(trackPermissionResult(
        before: before ?? after, after: after, granted: granted));
    return granted;
  }

  /// notification_permission_result, when the OS popup was answered. Never
  /// throws: a storage or analytics failure must not lose the permission
  /// answer or skip the token registration that follows it.
  @visibleForTesting
  Future<void> trackPermissionResult({
    required AuthorizationStatus before,
    required AuthorizationStatus after,
    required bool granted,
  }) async {
    try {
      // Only an answered OS popup is an event.
      final askedBefore =
          await _secureStorage.read(key: _permissionResultTrackedKey) != null;
      if (!shouldTrackPermissionResult(
        before: before,
        after: after,
        askedBefore: askedBefore,
        isAndroid: Platform.isAndroid,
      )) {
        return;
      }
      await _secureStorage.write(key: _permissionResultTrackedKey, value: '1');
      _track(AnalyticsEvents.notificationPermissionResult, <String, dynamic>{
        'granted': granted,
      });
    } catch (_) {
      // Flag unreadable or unwritable: skip the event.
    }
  }

  /// Fire-and-forget dispatch through the injected use case; sync throws and
  /// async errors are swallowed, as in `trackEvent()`.
  void _track(String eventName, Map<String, dynamic> attributes) {
    try {
      unawaited(
        _trackEvent(
          TrackEventParams(eventName: eventName, attributes: attributes),
        ).catchError((Object _) {}),
      );
    } catch (_) {}
  }

  /// Whether the OS popup was shown and answered this time: iOS asks only
  /// from notDetermined; any change of status was an answer; Android's
  /// first-ever ask starts from denied.
  @visibleForTesting
  static bool shouldTrackPermissionResult({
    required AuthorizationStatus before,
    required AuthorizationStatus after,
    required bool askedBefore,
    required bool isAndroid,
  }) =>
      before == AuthorizationStatus.notDetermined ||
      before != after ||
      (isAndroid && !askedBefore && before == AuthorizationStatus.denied);

  /// notification_token_register_fail params. [error] is null when the FCM
  /// token or the install id was missing, which counts as server-error.
  @visibleForTesting
  static Map<String, Object?> tokenRegisterFailParams({
    Object? error,
    required String trigger,
  }) =>
      {
        ...failureParams(
          error is NetworkException
              ? const NetworkFailure()
              : const ServerFailure(),
        ),
        'trigger': trigger,
      };

  @override
  Future<bool> isNotificationPermissionEnabled() async {
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<void> invalidateDevice() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) {
      // Clear synced signature so re-registration is not skipped by deduplication.
      await _secureStorage.delete(key: _lastSyncedTokenSignatureKey);
      return;
    }

    final response = await _networkClient.post<dynamic>(
      '/me/devices/invalidate',
      data: <String, dynamic>{
        'fcm_token': token,
      },
      retryOnUnauthorized: false,
    );
    CoreNetworkClient.ensureSuccess(response);

    // Clear synced signature so re-registration is not skipped by deduplication
    await _secureStorage.delete(key: _lastSyncedTokenSignatureKey);
  }

  // Queued with token syncs: deleting the token while getToken() is in flight
  // stalls that sync, and every later one behind it.
  @override
  Future<void> resetDeviceToken() {
    final task = _syncQueue.then((_) async {
      await FirebaseMessaging.instance.deleteToken();
      await _secureStorage.delete(key: _lastSyncedTokenSignatureKey);
    });
    _syncQueue = task.catchError((_) {});
    return task;
  }

  @override
  Future<List<NotificationMessage>> getInboxMessages({int page = 1}) async {
    final user = await _localDataSource.getUser();
    if (user?.mobile == null) return <NotificationMessage>[];

    final response = await _networkClient.get<dynamic>(
      '/me/notifications',
      queryParameters: <String, dynamic>{
        'page': page,
        'page_size': _pageSize,
      },
    );
    CoreNetworkClient.ensureSuccess(response);

    final dynamic data = _extractData(response.data);

    // BE returns { items: [...], page, page_size, total }
    dynamic rawList;
    if (data is Map<String, dynamic> && data['items'] != null) {
      rawList = data['items'];
    } else {
      rawList = data;
    }

    if (rawList is! List) return const <NotificationMessage>[];

    return rawList
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> json) => NotificationMessage.fromJson(json))
        .where((NotificationMessage n) => n.id > 0)
        .toList()
      ..sort((NotificationMessage a, NotificationMessage b) {
        final DateTime aTime =
            a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime bTime =
            b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
  }

  @override
  Future<int> getUnreadCount() async {
    final user = await _localDataSource.getUser();
    if (user?.mobile == null) return 0;

    final response = await _networkClient.get<dynamic>(
      '/me/notifications/unread-count',
    );
    CoreNetworkClient.ensureSuccess(response);

    final dynamic data = _extractData(response.data);

    if (data is int) return data;
    if (data is String) return int.tryParse(data) ?? 0;
    if (data is Map<String, dynamic>) {
      final dynamic count = data['count'] ?? data['unreadCount'];
      if (count is int) return count;
      if (count is String) return int.tryParse(count) ?? 0;
    }
    return 0;
  }

  @override
  Future<bool> markAsRead(int notificationId) async {
    if (notificationId <= 0) return false;
    final response = await _networkClient.patch<dynamic>(
      '/me/notifications/$notificationId/read',
    );
    final int statusCode = response.statusCode ?? 0;
    return statusCode >= 200 &&
        statusCode < 300 &&
        _responseSucceeded(response.data);
  }

  @override
  Future<bool> markAllAsRead() async {
    final response = await _networkClient.patch<dynamic>(
      '/me/notifications/read-all',
    );
    final int statusCode = response.statusCode ?? 0;
    return statusCode >= 200 &&
        statusCode < 300 &&
        _responseSucceeded(response.data);
  }

  Future<void> _syncQueue = Future<void>.value();

  @override
  Future<void> syncUserToken({
    required String trigger,
  }) {
    final task = _syncQueue.then((_) => _doSyncUserToken(trigger: trigger));
    _syncQueue = task.catchError((_) {});
    return task;
  }

  Future<void> _doSyncUserToken({
    required String trigger,
  }) async {
    final token = await FirebaseMessaging.instance.getToken();

    if (token == null || token.isEmpty) {
      _track(AnalyticsEvents.notificationTokenRegisterFail,
          tokenRegisterFailParams(trigger: trigger));
      return;
    }

    final String deviceId = HeaderInfoProvider.installId;
    if (deviceId.isEmpty) {
      _track(AnalyticsEvents.notificationTokenRegisterFail,
          tokenRegisterFailParams(trigger: trigger));
      return;
    }

    final user = await _localDataSource.getUser();
    if (user?.mobile == null) return;

    final signature = '$deviceId|${user?.mobile}|$token';
    final lastSignature = await _secureStorage.read(
      key: _lastSyncedTokenSignatureKey,
    );
    if (signature == lastSignature) return;

    try {
      final response = await _networkClient.post<dynamic>(
        '/me/devices',
        data: <String, dynamic>{
          'device_id': deviceId,
          'fcm_token': token,
          'os': Platform.operatingSystem.toUpperCase(),
          if (AppConstants.appVersion != null)
            'app_version': AppConstants.appVersion,
        },
      );
      CoreNetworkClient.ensureSuccess(response);
      await _secureStorage.write(
        key: _lastSyncedTokenSignatureKey,
        value: signature,
      );
    } catch (e) {
      _track(AnalyticsEvents.notificationTokenRegisterFail,
          tokenRegisterFailParams(error: e, trigger: trigger));
      rethrow;
    }
  }

  /// Extracts the `data` field from the BE wrapper { status, data, message }.
  dynamic _extractData(dynamic payload) {
    if (payload is Map<String, dynamic> && payload.containsKey('data')) {
      return payload['data'];
    }
    return payload;
  }

  bool _responseSucceeded(dynamic data) {
    if (data == null) return true;
    if (data is bool) return data;
    if (data is Map<String, dynamic>) {
      final dynamic status = data['status'];
      if (status is int) return status >= 200 && status < 300;
      final dynamic success = data['success'];
      if (success is bool) return success;
    }
    return true;
  }
}
