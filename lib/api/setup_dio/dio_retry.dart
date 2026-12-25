import 'dart:async';
import 'dart:io' show HttpDate, HttpException;

import 'package:dio/dio.dart';

/// Mặc định chỉ GET được retry. Với thao tác ghi, chỉ bật khi API chống trùng.
///
/// ```dart
/// await client.post('/orders', options: Options(
///   extra: {RetryInterceptor.allowRetry: true},
/// ));
/// await client.get('/feed', options: Options(
///   extra: {RetryInterceptor.allowRetry: false},
/// ));
/// ```
class RetryInterceptor extends Interceptor {
  /// Trong Options.extra, true bật, false tắt, bỏ trống chỉ cho phép GET.
  static const allowRetry = 'moniva.dio.allowRetry';
  static const _retryCount = 'moniva.dio.retryCount';

  /// Thêm hoặc xóa mã tại đây để đổi mặc định cho toàn bộ DioClient.
  /// Truyền statusCodes khi tạo interceptor để thay danh sách cho riêng một Dio.
  static const defaultStatusCodes = <int>[
    408, // Request Timeout
    429, // Too Many Requests
    502, // Bad Gateway
    503, // Service Unavailable
    504, // Gateway Timeout
  ];

  /// Lỗi tạm thời khi chưa nhận được phản hồi HTTP.
  static const retryableErrors = <DioExceptionType>{
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
  };

  static const maxRetryAfter = Duration(seconds: 30);

  final Dio dio;
  final Set<int> statusCodes;

  /// Số lần gửi lại, không tính lần gửi đầu tiên.
  final int maxRetries;

  RetryInterceptor({
    required this.dio,
    List<int>? statusCodes,
    this.maxRetries = 3,
  }) : statusCodes = (statusCodes ?? defaultStatusCodes).toSet();

  // DioClient vẫn cần nhận diện mọi lỗi 5xx để gọi onServerError.
  static bool isServerError(int? status) =>
      status != null && status >= 500 && status <= 599;

  bool _canRetry(DioException error) {
    final options = error.requestOptions;
    final flag = options.extra[allowRetry];
    final enabled = flag == null
        ? options.method.toUpperCase() == 'GET'
        : flag == true;
    if (!enabled ||
        options.data is Stream ||
        error.type == DioExceptionType.cancel ||
        error.type == DioExceptionType.badCertificate) {
      return false;
    }

    final status = error.response?.statusCode;
    if (status == null) return retryableErrors.contains(error.type);
    // 401 luôn do onUnauthorized xử lý, kể cả khi cấu hình riêng.
    return status != 401 && statusCodes.contains(status);
  }

  /// Tôn trọng Retry-After dạng số giây hoặc ngày HTTP. Nếu phải đợi quá
  /// lâu, trả lỗi hiện tại để tránh gửi lại sớm hơn yêu cầu của server.
  Duration? _retryDelay(Response? response) {
    final value = response?.headers['retry-after']?.firstOrNull?.trim();
    if (value != null) {
      final seconds = int.tryParse(value, radix: 10);
      if (seconds != null && seconds >= 0) {
        return seconds <= maxRetryAfter.inSeconds
            ? Duration(seconds: seconds)
            : null;
      }
      try {
        final delay = HttpDate.parse(value).difference(DateTime.now());
        if (delay > maxRetryAfter) return null;
        if (!delay.isNegative) return delay;
      } on HttpException {
        // Header sai định dạng, dùng thời gian chờ mặc định bên dưới.
      }
    }
    return response?.statusCode == 429
        ? const Duration(seconds: 1)
        : Duration.zero;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final token = options.cancelToken;
    final count = options.extra[_retryCount] as int? ?? 0;
    final cancellation = token?.cancelError;
    if (cancellation != null) return handler.next(cancellation);
    if (count >= maxRetries || !_canRetry(err)) return handler.next(err);

    final delay = _retryDelay(err.response);
    if (delay == null) return handler.next(err);
    if (delay > Duration.zero) {
      if (token == null) {
        await Future<void>.delayed(delay);
      } else {
        try {
          return handler.next(await token.whenCancel.timeout(delay));
        } on TimeoutException {
          // Hết thời gian chờ và request chưa bị hủy.
        }
      }
    }

    try {
      final data = options.data;
      final retry = options.copyWith(
        data: data is FormData ? data.clone() : data,
        extra: {...options.extra, _retryCount: count + 1},
      );
      handler.resolve(await dio.fetch(retry));
    } on DioException catch (lastError) {
      handler.next(lastError);
    } catch (error, stackTrace) {
      handler.next(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
