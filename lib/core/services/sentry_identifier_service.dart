import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class SentryIdentifierService {
  SentryIdentifierService._();

  static const String _cacheKey = 'sentry_identifier_cache';
  static final SentryIdentifierService _instance = SentryIdentifierService._();

  static SentryIdentifierService get instance => _instance;

  Map<String, String>? _cache;

  Future<String> getSentryIdentifier(
    String userId, {
    Future<String?> Function(String userId)? fetchFromBackend,
  }) async {
    await _loadCache();
    if (_cache != null && _cache!.containsKey(userId)) {
      return _cache![userId]!;
    }

    String? identifier;
    if (fetchFromBackend != null) {
      try {
        identifier = await fetchFromBackend(userId);
      } catch (e) {
        debugPrint('Failed to fetch Sentry identifier from backend: $e');
      }
    }

    identifier ??= _generateIdentifier(userId);

    await _cacheIdentifier(userId, identifier);

    return identifier;
  }

  String _generateIdentifier(String userId) {
    final bytes = utf8.encode(userId);
    final digest = sha256.convert(bytes);
    final hash = digest.toString().substring(0, 16);

    return 'sentry_$hash';
  }

  Future<void> _loadCache() async {
    if (_cache != null) return; // Already loaded

    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheJson = prefs.getString(_cacheKey);

      if (cacheJson != null) {
        final decoded = json.decode(cacheJson) as Map<String, dynamic>;
        _cache = decoded.map((key, value) => MapEntry(key, value.toString()));
      } else {
        _cache = {};
      }
    } catch (e) {
      debugPrint('Failed to load Sentry identifier cache: $e');
      _cache = {};
    }
  }

  Future<void> _cacheIdentifier(String userId, String identifier) async {
    await _loadCache();
    _cache![userId] = identifier;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(_cache));
    } catch (e) {
      debugPrint('Failed to save Sentry identifier cache: $e');
    }
  }

  Future<void> clearUser(String userId) async {
    await _loadCache();
    _cache?.remove(userId);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json.encode(_cache));
    } catch (e) {
      debugPrint('Failed to clear Sentry identifier from cache: $e');
    }
  }

  Future<void> clearAll() async {
    _cache = {};

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (e) {
      debugPrint('Failed to clear Sentry identifier cache: $e');
    }
  }

  Future<String?> getCachedIdentifier(String userId) async {
    await _loadCache();
    return _cache?[userId];
  }
}
