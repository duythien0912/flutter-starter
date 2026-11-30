import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:dio_cache_interceptor_hive_store/dio_cache_interceptor_hive_store.dart';
import 'package:flutter/foundation.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:logger/logger.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart' show SentryLevel;
import '../constants/app_constants.dart';
import '../error/exceptions.dart';
import '../services/sentry_config.dart';
import '../services/ume_debug_kit.dart';
import 'header_info_provider.dart';

part 'der_utils.dart';

class CoreNetworkClient {
  static const int maxRetries = 3;

  /// 4xx bodies reach the interceptors as responses (401 handling reads them);
  /// 404 and 5xx are errors.
  static bool acceptsStatus(int? status) =>
      status != null && status < 500 && status != 404;

  /// Throws for a non-2xx [response]. Calls that don't read the status
  /// themselves must use it, since [acceptsStatus] returns 4xx as data.
  static void ensureSuccess(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) return;
    final data = response.data;
    final message = data is Map && data['message'] is String
        ? data['message'] as String
        : 'Request failed ($status)';
    if (status == 401) throw UnauthorizedException(message);
    throw ServerException(message, statusCode: status);
  }

  static const _refreshAttemptedKey = 'token_refresh_attempted';

  late final Dio _dio;
  final Logger _logger = Logger();

  late final CacheOptions _cacheOptions;

  final List<String> _certificateHashes;

  final Future<String> Function()? _onRefreshToken;
  final Future<void> Function()? _onUnauthorized;
  final Future<String?> Function()? _onGetToken;

  AppLocalizations Function()? _getLocalizations;

  /// The one refresh call in flight; every 401 that arrives meanwhile awaits it.
  Future<String?>? _refreshInFlight;

  /// The one logout in flight, so concurrent 401s end the session once.
  Future<void>? _endingSession;

  void setLocalizationGetter(AppLocalizations Function()? getter) {
    _getLocalizations = getter;
  }

  CoreNetworkClient._internal({
    required String baseUrl,
    required Map<String, dynamic> headers,
    required List<String> certificateHashes,
    required Future<String> Function()? onRefreshToken,
    required Future<void> Function()? onUnauthorized,
    required Future<String?> Function()? onGetToken,
    required AppLocalizations Function()? getLocalizations,
  })  : _certificateHashes = certificateHashes,
        _onRefreshToken = onRefreshToken,
        _onUnauthorized = onUnauthorized,
        _onGetToken = onGetToken,
        _getLocalizations = getLocalizations {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        sendTimeout: AppConstants.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...headers,
        },
        validateStatus: acceptsStatus,
      ),
    );
  }

  static Future<CoreNetworkClient> create({
    String? baseUrl,
    Map<String, dynamic>? headers,
    List<String>? certificateHashes,
    Future<String> Function()? onRefreshToken,
    Future<void> Function()? onUnauthorized,
    Future<String?> Function()? onGetToken,
    Duration? defaultCacheMaxAge,
    AppLocalizations Function()? getLocalizations,
  }) async {
    final client = CoreNetworkClient._internal(
      baseUrl: baseUrl ?? AppConstants.baseUrl,
      headers: headers ?? {},
      certificateHashes: certificateHashes ?? [],
      onRefreshToken: onRefreshToken,
      onUnauthorized: onUnauthorized,
      onGetToken: onGetToken,
      getLocalizations: getLocalizations,
    );

    await client._initializeCacheOptions(defaultCacheMaxAge);
    client._initializeInterceptors();
    UmeDebugKit.attachDio(client._dio);
    client._setupSSLPinning();

    return client;
  }

  @visibleForTesting
  CoreNetworkClient.test({
    required Dio dio,
    required CacheOptions cacheOptions,
    List<String>? certificateHashes,
    Future<String> Function()? onRefreshToken,
    Future<void> Function()? onUnauthorized,
    Future<String?> Function()? onGetToken,
    AppLocalizations Function()? getLocalizations,
  })  : _dio = dio,
        _cacheOptions = cacheOptions,
        _certificateHashes = certificateHashes ?? [],
        _onRefreshToken = onRefreshToken,
        _onUnauthorized = onUnauthorized,
        _onGetToken = onGetToken,
        _getLocalizations = getLocalizations {
    _initializeInterceptors();
  }

  Future<void> _initializeCacheOptions(Duration? defaultCacheMaxAge) async {
    final cacheDir = await getTemporaryDirectory();
    final cacheStore = HiveCacheStore(
      cacheDir.path,
      hiveBoxName: 'dio_cache',
    );

    _cacheOptions = CacheOptions(
      store: cacheStore,
      policy: CachePolicy.request,
      priority: CachePriority.normal,
      maxStale: defaultCacheMaxAge ?? const Duration(days: 7),
      hitCacheOnErrorExcept: [401, 403],
      keyBuilder: CacheOptions.defaultCacheKeyBuilder,
      allowPostMethod: false,
    );

    _logger.i('Cache store initialized at: ${cacheDir.path}');
    _logger.i(
        'Default cache max age: ${defaultCacheMaxAge ?? const Duration(days: 7)}');
  }

  void _initializeInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          SentryConfig.addBreadcrumb(
            'HTTP ${options.method}',
            category: 'http',
            data: {
              'url': options.uri.toString(),
              'method': options.method,
            },
          );

          final hasAuthorizationHeader = options.headers.keys.any(
            (key) => key.toString().toLowerCase() == 'authorization',
          );
          if (!hasAuthorizationHeader) {
            final token = await _getAuthToken();
            if (token != null) {
              options.headers['Authorization'] = token;
            }
          }
          options.headers.addAll(HeaderInfoProvider.headers);
          options.headers['x-request-id'] =
              HeaderInfoProvider.generateRequestId();

          return handler.next(options);
        },
        onResponse: (response, handler) async {
          SentryConfig.addBreadcrumb(
            'HTTP Response ${response.statusCode}',
            category: 'http',
            data: {
              'url': response.requestOptions.uri.toString(),
              'status_code': response.statusCode,
            },
          );

          final requestPath = response.requestOptions.path;
          final skipTokenRefreshPaths = [
            '/auth/mobile/verify-otp',
            '/auth/mobile/request-otp',
            '/auth/mobile/refresh-token',
          ];
          final skipTokenRefresh =
              skipTokenRefreshPaths.any((p) => requestPath.contains(p));

          if (!skipTokenRefresh && response.statusCode == 401) {
            _logger.w('Received 401 Unauthorized - attempting token refresh');
            try {
              final refreshed =
                  await _handleUnauthorized(response.requestOptions);
              if (refreshed != null) {
                return handler.resolve(refreshed);
              }
              return handler.reject(
                DioException(
                  requestOptions: response.requestOptions,
                  response: response,
                  type: DioExceptionType.badResponse,
                ),
              );
            } on DioException catch (e) {
              return handler.reject(e);
            } catch (e) {
              return handler.reject(
                _refreshError(response.requestOptions, e),
              );
            }
          }

          if (response.statusCode != null &&
              response.statusCode! >= 200 &&
              response.statusCode! < 300 &&
              response.data is Map<String, dynamic>) {
            final data = response.data as Map<String, dynamic>;

            if (data.containsKey('success') && data['success'] == false) {
              final message = data['message'] as String?;
              _logger.w('API returned success=false: $message');

              return handler.reject(
                DioException(
                  requestOptions: response.requestOptions,
                  response: response,
                  type: DioExceptionType.badResponse,
                  error: ServerException(
                    message ?? 'Request failed',
                    statusCode: response.statusCode,
                  ),
                ),
              );
            }
          }

          return handler.next(response);
        },
        onError: (error, handler) async {
          _logger.e(
            'ERROR[${error.response?.statusCode}] <= ${error.requestOptions.uri}',
            error: error.error,
          );

          SentryConfig.addBreadcrumb(
            'HTTP Error ${error.response?.statusCode ?? "Unknown"}',
            category: 'http.error',
            data: {
              'url': error.requestOptions.uri.toString(),
              'status_code': error.response?.statusCode,
              'error': error.message,
            },
          );

          final retryAttempt = error.requestOptions.extra['retry_attempt'] ?? 0;
          final isRetryable = RetryInterceptor.shouldRetry(error);
          final shouldReport = !isRetryable || retryAttempt >= maxRetries;

          if (shouldReport) {
            final isConnectivityError =
                error.type == DioExceptionType.connectionError ||
                    error.type == DioExceptionType.connectionTimeout ||
                    error.type == DioExceptionType.sendTimeout ||
                    error.type == DioExceptionType.receiveTimeout;
            final isServerError = error.response?.statusCode != null &&
                error.response!.statusCode! >= 500;
            final isUnknownNetworkError = !isConnectivityError &&
                !isServerError &&
                error.response?.statusCode == null;

            List<String>? fingerprint;
            if (isConnectivityError) {
              fingerprint = ['dio-connectivity-error'];
            } else if (isServerError) {
              fingerprint = ['dio-server-error-5xx'];
            } else if (isUnknownNetworkError) {
              fingerprint = ['dio-unknown-network-error'];
            }

            if (fingerprint != null) {
              SentryConfig.captureException(
                error,
                stackTrace: error.stackTrace,
                hint: '${error.type.name}: ${error.requestOptions.uri}',
                withScope: (scope) {
                  scope.fingerprint = fingerprint!;
                  scope.setTag('manual_capture', 'true');
                  scope.setTag('dio_error_type', error.type.name);
                  scope.level = isConnectivityError
                      ? SentryLevel.warning
                      : SentryLevel.error;
                },
              );
            }
          }

          if (error.response?.statusCode == 404) {
            final data = error.response?.data;
            final message = (data is Map<String, dynamic>)
                ? (data['message'] as String? ?? 'Resource not found')
                : 'Resource not found';
            return handler.reject(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                type: DioExceptionType.badResponse,
                error: ServerException(message, statusCode: 404),
              ),
            );
          }

          final errorPath = error.requestOptions.path;
          final skipPaths = [
            '/auth/mobile/verify-otp',
            '/auth/mobile/request-otp',
            '/auth/mobile/refresh-token',
          ];
          final skipRefresh = skipPaths.any((p) => errorPath.contains(p));

          if (!skipRefresh && error.response?.statusCode == 401) {
            try {
              final refreshed = await _handleUnauthorized(error.requestOptions);
              if (refreshed != null) {
                return handler.resolve(refreshed);
              }
            } on DioException catch (e) {
              return handler.next(e);
            } catch (e) {
              return handler.next(_refreshError(error.requestOptions, e));
            }
          }

          return handler.next(error);
        },
      ),
    );

    _dio.interceptors.add(DioCacheInterceptor(options: _cacheOptions));

    _dio.interceptors.add(
      RetryInterceptor(
        dio: _dio,
        logger: _logger,
        retries: maxRetries,
        retryDelays: const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 4),
        ],
      ),
    );
  }

  void _setupSSLPinning() {
    if (_certificateHashes.isEmpty) {
      _logger.w('SSL Pinning disabled - No certificate hashes provided');
      return;
    }

    (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
      final securityContext = SecurityContext(withTrustedRoots: false);
      final client = HttpClient(context: securityContext);

      client.badCertificateCallback = (cert, host, port) {
        final certHash = _getCertificateHash(cert); // defined in der_utils.dart
        final isValid = _certificateHashes.contains(certHash);

        if (!isValid) {
          _logger.e('SSL Certificate pinning failed for $host:$port');
          _logger.e('Expected one of: ${_certificateHashes.join(', ')}');
          _logger.e('Received: $certHash');
        }

        return isValid;
      };

      return client;
    };

    _logger.i(
        'SSL Certificate Pinning enabled with ${_certificateHashes.length} pinned hash(es)');
  }

  Map<String, dynamic> _buildCacheOptions({
    CachePolicy? policy,
    Duration? maxAge,
  }) {
    if (policy == null && maxAge == null) {
      return _cacheOptions.toExtra();
    }

    return _cacheOptions
        .copyWith(
          policy: policy,
          maxStale: maxAge != null ? Nullable(maxAge) : null,
        )
        .toExtra();
  }

  Future<String?> _getAuthToken() async {
    if (_onGetToken != null) {
      try {
        return await _onGetToken();
      } catch (e) {
        _logger.w('Failed to get auth token: $e');
        return null;
      }
    }
    return null;
  }

  /// Retries [requestOptions] with a fresh token. Returns null when the
  /// session is gone (logout already triggered) or the request opts out;
  /// throws when the refresh could not run (offline, 5xx) so the caller sees
  /// that error and the session stays.
  Future<Response?> _handleUnauthorized(RequestOptions requestOptions) async {
    if (requestOptions.method.toUpperCase() == 'POST' &&
        requestOptions.extra['retry_on_unauthorized'] != true) {
      _logger.w(
          'POST 401 without retryOnUnauthorized - propagating as UnauthorizedException');
      return null;
    }

    final currentToken = await _getAuthToken();
    // No session left (never signed in, or another 401 already ended it).
    if (currentToken == null || currentToken.isEmpty) return null;
    final bool sentCurrentToken =
        currentToken == _authorizationOf(requestOptions);

    if (requestOptions.extra[_refreshAttemptedKey] == true) {
      // Only end the session that rejected this request, not a newer one.
      if (sentCurrentToken) {
        _logger.w('Fresh token rejected too - ending session');
        await _endSessionOnce();
      }
      return null;
    }

    if (_onRefreshToken == null) {
      _logger.w('Token refresh callback not configured');
      await _endSessionOnce();
      return null;
    }

    // A 401 for a token that has since been replaced only needs a retry.
    final String? token =
        sentCurrentToken ? await _refreshOnce(currentToken) : currentToken;
    if (token == null) return null;

    requestOptions.extra[_refreshAttemptedKey] = true;
    return _retryWithNewToken(requestOptions, token);
  }

  Future<String?> _refreshOnce(String expiredToken) {
    return _refreshInFlight ??=
        _refresh(expiredToken).whenComplete(() => _refreshInFlight = null);
  }

  Future<String?> _refresh(String expiredToken) async {
    _logger.i('Attempting to refresh authentication token');
    try {
      final token = await _onRefreshToken!();
      if (token.isEmpty) throw UnauthorizedException('Empty access token');
      return token;
    } on UnauthorizedException catch (e) {
      // A logout or new login during the refresh already replaced the session.
      final now = await _getAuthToken();
      if (now != null && now.isNotEmpty && now != expiredToken) return null;
      _logger.e('Refresh token rejected - ending session', error: e);
      await _endSessionOnce();
      return null;
    }
  }

  Future<void> _endSessionOnce() async {
    final onUnauthorized = _onUnauthorized;
    if (onUnauthorized == null) return;
    await (_endingSession ??=
        onUnauthorized().whenComplete(() => _endingSession = null));
  }

  static String? _authorizationOf(RequestOptions options) {
    for (final entry in options.headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') {
        return entry.value?.toString();
      }
    }
    return null;
  }

  DioException _refreshError(RequestOptions requestOptions, Object error) {
    _logger.w('Token refresh failed without ending the session', error: error);
    return DioException(
      requestOptions: requestOptions,
      type: DioExceptionType.unknown,
      error: error is AppException ? error : ServerException(error.toString()),
    );
  }

  Future<Response?> _retryWithNewToken(
    RequestOptions requestOptions,
    String newToken,
  ) async {
    try {
      requestOptions.headers['Authorization'] = newToken;

      dynamic retryData = requestOptions.data;
      if (retryData is FormData) {
        final factory = requestOptions.extra['form_data_factory'];
        if (factory is Future<FormData> Function()) {
          retryData = await factory();
        } else {
          _logger.w(
              'FormData cannot be replayed without form_data_factory in extra - retry body may be empty');
        }
      }

      return await _dio.request(
        requestOptions.path,
        data: retryData,
        queryParameters: requestOptions.queryParameters,
        options: Options(
          method: requestOptions.method,
          headers: requestOptions.headers,
          extra: requestOptions.extra,
          validateStatus: requestOptions.validateStatus,
        ),
      );
    } catch (e) {
      _logger.e('Failed to retry request after token refresh', error: e);
      rethrow;
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    CachePolicy? cachePolicy,
    Duration? maxAge,
    bool forceRefresh = false,
    bool ignoreServerCacheHeaders = false,
  }) async {
    try {
      CachePolicy? resolvedPolicy;
      if (forceRefresh) {
        resolvedPolicy = CachePolicy.refresh;
      } else if (ignoreServerCacheHeaders && cachePolicy == null) {
        resolvedPolicy = CachePolicy.forceCache;
      } else {
        resolvedPolicy = cachePolicy;
      }

      final cacheOptions = _buildCacheOptions(
        policy: resolvedPolicy,
        maxAge: maxAge,
      );

      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options?.copyWith(extra: cacheOptions) ??
            Options(extra: cacheOptions),
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool retryOnUnauthorized = true,
  }) async {
    try {
      final cacheExtra = _buildCacheOptions(policy: CachePolicy.noCache);
      final mergedExtra = {
        ...?options?.extra,
        ...cacheExtra,
        if (retryOnUnauthorized) 'retry_on_unauthorized': true,
      };

      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options?.copyWith(extra: mergedExtra) ??
            Options(extra: mergedExtra),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    final l10n = _getLocalizations?.call();

    final cause = error.error;
    if (error.type == DioExceptionType.unknown && cause is AppException) {
      return cause;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException(
          l10n?.errorConnectionTimeout ??
              'Connection timeout - Please check your internet',
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode == 401) {
          return UnauthorizedException(
            l10n?.errorSessionExpired ?? 'Session expired - Please login again',
          );
        } else if (statusCode == 404) {
          return ServerException(
            l10n?.errorResourceNotFound ?? 'Resource not found',
            statusCode: statusCode,
          );
        } else if (statusCode != null && statusCode >= 500) {
          return ServerException(
            l10n?.errorServerError ?? 'Server error - Please try again later',
          );
        }
        return ServerException(
          error.response?.data['message'] ??
              l10n?.errorGeneric ??
              'An error occurred',
        );

      case DioExceptionType.cancel:
        return NetworkException(
          l10n?.errorRequestCancelled ?? 'Request cancelled',
        );

      case DioExceptionType.connectionError:
        return NetworkException(
          l10n?.errorNoInternet ?? 'No internet connection',
        );

      default:
        return NetworkException(
          l10n?.errorNetworkGeneric ?? 'Network error occurred',
        );
    }
  }

  /// Drops every cached response, so the next user never sees the last one's.
  Future<void> clearCache() async {
    try {
      await _cacheOptions.store?.clean();
    } catch (e) {
      _logger.w('Failed to clear HTTP cache: $e');
    }
  }

  void close({bool force = false}) {
    _dio.close(force: force);
  }
}

class RetryInterceptor extends Interceptor {
  static const noRetryKey = 'no_retry';
  static const _idempotentMethods = {'GET', 'HEAD', 'OPTIONS'};

  final Dio dio;
  final Logger logger;
  final int retries;
  final List<Duration> retryDelays;

  RetryInterceptor({
    required this.dio,
    required this.logger,
    this.retries = 3,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
  });

  @override
  Future onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!shouldRetry(err)) {
      return handler.next(err);
    }

    final attempt = err.requestOptions.extra['retry_attempt'] ?? 0;

    if (attempt >= retries) {
      logger.w('Max retry attempts reached for ${err.requestOptions.uri}');
      return handler.next(err);
    }

    final delay = retryDelays[attempt.clamp(0, retryDelays.length - 1)];
    logger.i(
        'Retrying request (attempt ${attempt + 1}/$retries) after ${delay.inSeconds}s');

    await Future.delayed(delay);

    err.requestOptions.extra['retry_attempt'] = attempt + 1;

    try {
      final response = await dio.request(
        err.requestOptions.path,
        data: err.requestOptions.data,
        queryParameters: err.requestOptions.queryParameters,
        options: Options(
          method: err.requestOptions.method,
          headers: err.requestOptions.headers,
          extra: err.requestOptions.extra,
        ),
      );
      return handler.resolve(response);
    } on DioException catch (e) {
      return handler.next(e);
    }
  }

  static bool shouldRetry(DioException error) {
    if (error.requestOptions.extra[noRetryKey] == true) return false;
    // The server may have already handled a timed-out POST/PUT/PATCH/DELETE.
    if (!_idempotentMethods.contains(error.requestOptions.method.toUpperCase())) {
      return false;
    }
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError;
  }
}
