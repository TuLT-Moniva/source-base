import 'package:dio/dio.dart';

class TimingInterceptor extends Interceptor {
  static const _watchKey = 'moniva.dio.stopwatch';
  static const elapsedKey = 'moniva.dio.elapsedMs';
  int totalApiTime = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_watchKey] = Stopwatch()..start();
    handler.next(options);
  }

  void _finish(RequestOptions request) {
    final watch = request.extra.remove(_watchKey);
    if (watch is Stopwatch) {
      watch.stop();
      request.extra[elapsedKey] = watch.elapsedMilliseconds;
      totalApiTime += watch.elapsedMilliseconds;
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _finish(response.requestOptions);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _finish(err.requestOptions);
    handler.next(err);
  }
}
