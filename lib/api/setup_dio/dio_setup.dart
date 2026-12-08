import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../common/service/logger/http_inspector.dart';
import '../../utils/data_global.dart';
import '../url.dart';
import 'dio_error.dart';
import 'dio_retry.dart';
import 'time_interceptor.dart';

class DioClient {
  final Dio _dio;
  final timingInterceptor = TimingInterceptor();
  Duration receiveTimeout;

  DioClient(this._dio, {this.receiveTimeout = Endpoints.receiveTimeout}) {
    _dio
      ..options.baseUrl = Endpoints.baseUrl
      ..options.connectTimeout = Endpoints.connectionTimeout
      ..options.receiveTimeout = receiveTimeout
      ..options.sendTimeout = Endpoints.connectionTimeout
      ..options.responseType = ResponseType.json
      ..interceptors.add(timingInterceptor)
      ..interceptors.add(RetryInterceptor(dio: _dio));

    // Chỉ bật HTTP Inspector ở môi trường DEV để không ảnh hưởng performance
    if (AppDataGlobal.environment == 'DEV') {
      _dio.interceptors.add(HttpInspectorInterceptor());
    }
  }

  // ---------------------------------------------------------------------------
  // Helper: Ẩn x-client-secret khỏi header trước khi log
  // ---------------------------------------------------------------------------
  String _safeHeaders(Options? options) {
    return options?.headers.toString().replaceAll(
          RegExp(r'x-client-secret: [^,}]+,?'),
          '',
        ) ??
        '';
  }

  // ---------------------------------------------------------------------------
  // Helper: Log thành công
  // ---------------------------------------------------------------------------
  void _logSuccess({
    required String method,
    required Response response,
    required Options? options,
    Object? requestData,
    Map<String, dynamic>? queryParameters,
    bool disableLog = false,
  }) {
    if (disableLog) return;
    try {
      final headers = _safeHeaders(options);
      AppDataGlobal.log.logger.i(
        'API $method ${response.statusCode} - ${response.requestOptions.uri} '
        '(${timingInterceptor.totalApiTime}ms)\n'
        'Header: $headers\n'
        'Query: $queryParameters\n'
        'Body: $requestData\n'
        'Response: ${response.data}',
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Helper: Xử lý lỗi chung
  // ---------------------------------------------------------------------------
  Future<Response> _handleError({
    required String method,
    required String url,
    required DioException e,
    required Options? options,
    Object? requestData,
    Map<String, dynamic>? queryParameters,
    bool isHidePopup = false,
  }) async {
    EasyLoading.dismiss();

    final headers = _safeHeaders(options);

    // Log lỗi ra console
    AppDataGlobal.log.logger.e(
      'API $method ${e.response?.statusCode} - $url '
      '(${timingInterceptor.totalApiTime}ms)',
      error:
          'Header: $headers\nBody: $requestData\nQuery: $queryParameters\n'
          'Response: ${e.response?.data}',
    );

    if (kDebugMode) {
      final errorMessage = DioExceptions.fromDioError(e).toString();
      print(
        'Error $method $url: ${e.response?.statusCode ?? ''} $errorMessage',
      );
    }

    return Response(statusCode: 000, requestOptions: RequestOptions());
  }

  // ---------------------------------------------------------------------------
  // GET
  // ---------------------------------------------------------------------------
  Future<Response> get(
    String url, {
    String? baseUrl,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) async {
    try {
      _dio.options.headers = Endpoints.headers;
      if (baseUrl != null) _dio.options.baseUrl = baseUrl;

      final response = await _dio.get(
        url,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );

      _logSuccess(
        method: 'GET',
        response: response,
        options: options,
        queryParameters: queryParameters,
      );

      return response;
    } on DioException catch (e) {
      return _handleError(
        method: 'GET',
        url: url,
        e: e,
        options: options,
        queryParameters: queryParameters,
        isHidePopup: isHidePopup,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // POST
  // ---------------------------------------------------------------------------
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
  }) async {
    try {
      _dio.options.headers = Endpoints.headers;
      if (baseUrl != null) _dio.options.baseUrl = baseUrl;

      final response = await _dio.post(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      _logSuccess(
        method: 'POST',
        response: response,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
      );

      return response;
    } on DioException catch (e) {
      return _handleError(
        method: 'POST',
        url: url,
        e: e,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
        isHidePopup: isHidePopup,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // PUT
  // ---------------------------------------------------------------------------
  Future<Response> put(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) async {
    try {
      _dio.options.headers = Endpoints.headers;

      final response = await _dio.put(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      _logSuccess(
        method: 'PUT',
        response: response,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
      );

      return response;
    } on DioException catch (e) {
      return _handleError(
        method: 'PUT',
        url: url,
        e: e,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
        isHidePopup: isHidePopup,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // PATCH
  // ---------------------------------------------------------------------------
  Future<Response> patch(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isHidePopup = false,
  }) async {
    try {
      _dio.options.headers = Endpoints.headers;

      final response = await _dio.patch(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      _logSuccess(
        method: 'PATCH',
        response: response,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
      );

      return response;
    } on DioException catch (e) {
      return _handleError(
        method: 'PATCH',
        url: url,
        e: e,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
        isHidePopup: isHidePopup,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // DELETE
  // ---------------------------------------------------------------------------
  Future<Response> delete(
    String url, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool isHidePopup = false,
  }) async {
    try {
      _dio.options.headers = Endpoints.headers;

      final response = await _dio.delete(
        url,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

      _logSuccess(
        method: 'DELETE',
        response: response,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
      );

      return response;
    } on DioException catch (e) {
      return _handleError(
        method: 'DELETE',
        url: url,
        e: e,
        options: options,
        requestData: data,
        queryParameters: queryParameters,
        isHidePopup: isHidePopup,
      );
    }
  }
}

class Endpoints {
  static String baseUrl = mainURL;
  static const Duration receiveTimeout = Duration(seconds: 60);
  static const Duration connectionTimeout = Duration(seconds: 60);

  static Map<String, dynamic> headers = {"Content-Type": "application/json"};
}
