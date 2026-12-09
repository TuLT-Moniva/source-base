import 'package:dio/dio.dart';

/// Interceptor tự động retry khi gặp các status code chỉ định.
///
/// Cách dùng:
/// ```dart
/// dio.interceptors.add(RetryInterceptor(dio: dio));
///
/// // Tuỳ chỉnh status code và số lần retry
/// dio.interceptors.add(RetryInterceptor(
///   dio: dio,
///   statusCodes: [500, 502, 503, 525],
///   maxRetries: 5,
/// ));
/// ```
class RetryInterceptor extends Interceptor {
  final Dio dio;
  static const allowRetry = 'moniva.dio.allowRetry';

  static bool isServerError(int? status) =>
      status != null && status >= 500 && status <= 599;

  /// By default, retry all HTTP server errors.
  final Set<int> statusCodes;

  /// Số lần retry tối đa. Mặc định: 3.
  final int maxRetries;

  RetryInterceptor({
    required this.dio,
    List<int>? statusCodes,
    this.maxRetries = 3,
  }) : statusCodes =
           statusCodes?.toSet() ?? {for (var i = 500; i <= 599; i++) i};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;

    // Chỉ retry nếu status code nằm trong danh sách
    if (statusCode == null ||
        statusCode == 401 ||
        !statusCodes.contains(statusCode)) {
      return handler.next(err);
    }

    final options = err.requestOptions;
    final retryCount = options.extra['_retryCount'] as int? ?? 0;
    if (options.extra[allowRetry] == false ||
        retryCount >= maxRetries ||
        options.data is Stream ||
        options.cancelToken?.isCancelled == true) {
      return handler.next(err);
    }

    final data = options.data;
    final retry = options.copyWith(
      data: data is FormData ? data.clone() : data,
      extra: {...options.extra, '_retryCount': retryCount + 1},
    );
    try {
      handler.resolve(await dio.fetch(retry));
    } on DioException catch (lastError) {
      handler.next(lastError);
    }
  }
}
