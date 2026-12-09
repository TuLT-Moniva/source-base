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

  /// Danh sách status code sẽ được retry. Mặc định: [500, 525].
  final Set<int> statusCodes;

  /// Số lần retry tối đa. Mặc định: 3.
  final int maxRetries;

  RetryInterceptor({
    required this.dio,
    List<int> statusCodes = const [500, 525],
    this.maxRetries = 3,
  }) : statusCodes = statusCodes.toSet();

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;

    // Chỉ retry nếu status code nằm trong danh sách
    if (statusCode == null || !statusCodes.contains(statusCode)) {
      return handler.next(err);
    }

    final options = err.requestOptions;
    final readOnly = options.method == 'GET' || options.method == 'HEAD';
    final optedIn = options.extra[allowRetry] == true;
    final key = options.headers['Idempotency-Key'];
    final canReplay =
        readOnly || (optedIn && key is String && key.trim().isNotEmpty);
    final retryCount = options.extra['_retryCount'] as int? ?? 0;
    if (!canReplay ||
        retryCount >= maxRetries ||
        options.data is Stream ||
        options.data is FormData ||
        options.cancelToken?.isCancelled == true) {
      return handler.next(err);
    }

    final retry = options.copyWith(
      extra: {...options.extra, '_retryCount': retryCount + 1},
    );
    try {
      handler.resolve(await dio.fetch(retry));
    } on DioException catch (lastError) {
      handler.next(lastError);
    }
  }
}
