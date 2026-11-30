import 'dart:async';

import 'package:flutter/material.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../events/app_event_bus.dart';

class AppBackgroundRefreshService {
  AppBackgroundRefreshService({
    required AppEventBus eventBus,
    required Connectivity connectivity,
    Future<int> Function()? getUnreadCount,
  })  : _eventBus = eventBus,
        _connectivity = connectivity,
        _getUnreadCount = getUnreadCount;

  static const _lastForegroundRefreshKey = 'last_foreground_refresh';
  static const _lastUnreadCountKey = 'last_unread_count';

  final AppEventBus _eventBus;
  final Connectivity _connectivity;
  final Future<int> Function()? _getUnreadCount;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _wasOffline = false;

  // connectivity_plus reports `none` only when offline.
  static bool _isOffline(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.none);

  Future<void> startMonitoring() async {
    try {
      final initial = await _connectivity.checkConnectivity();
      _wasOffline = _isOffline(initial);
    } catch (e) {
      debugPrint(
          '[AppBackgroundRefreshService] Failed to check initial connectivity: $e');
      _wasOffline = false;
    }

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        final isOffline = _isOffline(results);
        if (!isOffline && _wasOffline) {
          _eventBus.fire(const ConnectivityRestoredEvent());
        }
        _wasOffline = isOffline;
      },
      onError: (Object e) {
        debugPrint(
            '[AppBackgroundRefreshService] Connectivity stream error: $e');
      },
    );
  }

  void dispose() {
    _connectivitySubscription?.cancel();
  }

  Future<void> handleAppResumed() async {
    try {
      final connectivityResults = await _connectivity.checkConnectivity();
      if (_isOffline(connectivityResults)) {
        return;
      }

      if (await _shouldBackgroundRefresh()) {
        _eventBus.fire(const AppForegroundRefreshRequestedEvent());
        return;
      }

      if (await _hasUnreadCountChanged()) {
        _eventBus.fire(const AppForegroundRefreshRequestedEvent());
        return;
      }
    } catch (error, stackTrace) {
      debugPrint(
        '[AppBackgroundRefreshService] Failed to handle app resume refresh. $error $stackTrace',
      );
    }
  }

  Future<bool> _shouldBackgroundRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final lastMillis = prefs.getInt(_lastForegroundRefreshKey);

    if (lastMillis != null) {
      final elapsed = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(lastMillis),
      );
      if (elapsed < const Duration(minutes: 5)) return false;
    }

    await prefs.setInt(
      _lastForegroundRefreshKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    return true;
  }

  Future<bool> _hasUnreadCountChanged() async {
    try {
      final getUnreadCount = _getUnreadCount;
      if (getUnreadCount == null) return false;
      final count = await getUnreadCount();
      final preferences = await SharedPreferences.getInstance();
      final cachedCount = preferences.getInt(_lastUnreadCountKey);

      await preferences.setInt(_lastUnreadCountKey, count);

      return cachedCount != null && cachedCount != count;
    } catch (error) {
      debugPrint(
        '[AppBackgroundRefreshService] Failed to check unread count. $error',
      );
      return false;
    }
  }
}
