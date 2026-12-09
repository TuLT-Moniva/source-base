import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../common/service/logger/http_inspector.dart';
import '../../utils/data_global.dart';
import '../url.dart';
import '../../common/service/logger/http_log_data.dart';
import 'api_error_actions.dart';
import 'dio_retry.dart';
import 'time_interceptor.dart';

class DioClient {
  final Dio _dio;
  final timingInterceptor = TimingInterceptor();
  Duration receiveTimeout;

  final ApiErrorActions errorActions;

  DioClient(
    this._dio, {
    this.receiveTimeout = Endpoints.receiveTimeout,
    this.errorActions = const ApiErrorActions(),
  }) {
    if (_dio.options.baseUrl.isEmpty) _dio.options.baseUrl = Endpoints.baseUrl;
    _dio.options.connectTimeout ??= Endpoints.connectionTimeout;
    _dio.options.receiveTimeout ??= receiveTimeout;
    _dio.options.sendTimeout ??= Endpoints.connectionTimeout;
    _dio.interceptors.add(timingInterceptor);
    if (kDebugMode && AppDataGlobal.environment == 'DEV') {
      _dio.interceptors.add(HttpInspectorInterceptor());
    }
    _dio.interceptors.add(RetryInterceptor(dio: _dio));
  }

  static const errorTypeKey = 'moniva.dio.errorType';

  Future<Response> _request(
    String method,
    String path, {
    String? baseUrl,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    ProgressCallback? onSendProgress,
  }) async {
    final headers = {
      for (final entry in Endpoints.headers.entries)
        if (!_dio.options.headers.containsKey(entry.key))
          entry.key: entry.value,
      ...?options?.headers,
    };
    final validate = options?.validateStatus ?? _dio.options.validateStatus;
    final requestOptions = (options ?? Options()).copyWith(
      validateStatus: (status) =>
          status != 401 &&
          !RetryInterceptor.isServerError(status) &&
          validate(status),
      method: method,
      headers: headers,
    );
    final target = baseUrl == null
        ? path
        : RequestOptions(baseUrl: baseUrl, path: path).uri.toString();
    final watch = Stopwatch()..start();
    late final Response response;
    DioExceptionType? errorType;
    try {
      response = await _dio.request(
        target,
        data: data,
        options: requestOptions,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (error) {
      EasyLoading.dismiss();
      final request = error.requestOptions.path.isEmpty
          ? requestOptions.compose(
              _dio.options,
              target,
              data: data,
              queryParameters: queryParameters,
            )
          : error.requestOptions;
      response =
          error.response ?? Response(statusCode: 0, requestOptions: request);
      errorType = error.type;
    }
    watch.stop();
    response.extra = {
      ...response.extra,
      if (errorType != null) errorTypeKey: errorType,
      TimingInterceptor.elapsedKey: watch.elapsedMilliseconds,
    };
    if (kDebugMode) {
      final request = response.requestOptions;
      final message =
          'API $method ${response.statusCode} - ${HttpLogData.url(request.uri)} '
          '(${watch.elapsedMilliseconds}ms)';
      if (errorType != null) {
        AppDataGlobal.log.logger.e(message, error: errorType);
      } else {
        AppDataGlobal.log.logger.i(message);
      }
    }
    // Dispatch once at the client boundary, after all Dio retries have settled.
    if (response.statusCode == 401) {
      await errorActions.onUnauthorized(response);
    } else if (RetryInterceptor.isServerError(response.statusCode)) {
      await errorActions.onServerError(response);
    }
    return response;
  }

  Future<Response> get(
    String url, {
    String? baseUrl,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) => _request(
    'GET',
    url,
    baseUrl: baseUrl,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onReceiveProgress: onReceiveProgress,
  );

  Future<Response> post(
    String url, {
    data,
    String? baseUrl,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) => _request(
    'POST',
    url,
    baseUrl: baseUrl,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  Future<Response> put(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) => _request(
    'PUT',
    url,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  Future<Response> patch(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) => _request(
    'PATCH',
    url,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  Future<Response> delete(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool isHidePopup = false,
  }) => _request(
    'DELETE',
    url,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );
}

class Endpoints {
  static String baseUrl = mainURL;
  static const Duration receiveTimeout = Duration(seconds: 60);
  static const Duration connectionTimeout = Duration(seconds: 60);

  static Map<String, dynamic> headers = {"Content-Type": "application/json"};
}
