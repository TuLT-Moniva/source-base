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
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;

    // Chỉ retry nếu status code nằm trong danh sách
    if (statusCode == null || !statusCodes.contains(statusCode)) {
      return handler.next(err);
    }

    final options = err.requestOptions;
    final retryCount = options.extra['_retryCount'] as int? ?? 0;

    // Đã vượt quá số lần retry cho phép
    if (retryCount >= maxRetries) {
      return handler.next(err);
    }

    // Tăng bộ đếm retry
    options.extra['_retryCount'] = retryCount + 1;

    try {
      final response = await dio.fetch(options);
      return handler.resolve(response);
    } catch (_) {
      return handler.next(err);
    }
  }
}
