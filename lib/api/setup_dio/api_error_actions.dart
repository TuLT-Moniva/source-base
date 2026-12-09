import 'package:dio/dio.dart';

/// Customize these hooks for each app. The response belongs to the last attempt.
class ApiErrorActions {
  const ApiErrorActions();

  Future<void> onUnauthorized(Response response) async {}

  Future<void> onServerError(Response response) async {}
}
