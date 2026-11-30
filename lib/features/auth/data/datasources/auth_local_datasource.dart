import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/login_response_model.dart';
import '../models/auth_tokens_model.dart';
import '../../../../core/error/exceptions.dart';

abstract class AuthLocalDataSource {
  Future<void> saveUser(UserModel user);

  Future<void> saveTokens(AuthTokensModel tokens);

  Future<UserModel?> getUser();

  Future<String?> getCustomerId();

  Future<AuthTokensModel?> getTokens();

  Future<void> clearAuthData();

  Future<bool> isLoggedIn();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final FlutterSecureStorage secureStorage;

  static const _userKey = 'auth_user';
  static const _tokensKey = 'auth_tokens';

  AuthLocalDataSourceImpl({required this.secureStorage});

  @override
  Future<void> saveUser(UserModel user) async {
    try {
      final userJson = jsonEncode(user.toJson());
      await secureStorage.write(key: _userKey, value: userJson);
    } catch (e) {
      throw CacheException('Failed to save user data: $e');
    }
  }

  @override
  Future<void> saveTokens(AuthTokensModel tokens) async {
    try {
      final tokensJson = jsonEncode(tokens.toJson());
      await secureStorage.write(key: _tokensKey, value: tokensJson);
    } catch (e) {
      throw CacheException('Failed to save tokens: $e');
    }
  }

  @override
  Future<UserModel?> getUser() async {
    try {
      final userJson = await secureStorage.read(key: _userKey);
      if (userJson == null) return null;

      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      return UserModel.fromJson(userMap);
    } catch (e) {
      throw CacheException('Failed to retrieve user data: $e');
    }
  }

  @override
  Future<String?> getCustomerId() async {
    try {
      final user = await getUser();
      return user?.userId;
    } catch (e) {
      throw CacheException('Failed to retrieve customer ID: $e');
    }
  }

  @override
  Future<AuthTokensModel?> getTokens() async {
    try {
      final tokensJson = await secureStorage.read(key: _tokensKey);
      if (tokensJson == null) return null;

      final tokensMap = jsonDecode(tokensJson) as Map<String, dynamic>;
      return AuthTokensModel.fromJson(tokensMap);
    } catch (e) {
      throw CacheException('Failed to retrieve tokens: $e');
    }
  }

  @override
  Future<void> clearAuthData() async {
    try {
      await Future.wait([
        secureStorage.delete(key: _userKey),
        secureStorage.delete(key: _tokensKey),
      ]);
    } catch (e) {
      throw CacheException('Failed to clear auth data: $e');
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    try {
      final tokens = await getTokens();
      return tokens != null;
    } catch (e) {
      return false;
    }
  }
}
