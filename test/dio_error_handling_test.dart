import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Keep the test usable when the starter package is renamed.
// ignore: avoid_relative_lib_imports
import '../lib/api/setup_dio/dio_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a failed request returns the client error response on first use',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(DioException(requestOptions: options));
          },
        ),
      );
      final response = await DioClient(dio).get('/unavailable');

      expect(response.statusCode, 0);
    },
  );
}
