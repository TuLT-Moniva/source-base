import 'dart:async';

import 'package:flutter/foundation.dart';

enum ErrorSource { startup, framework, platform, zone }

typedef ErrorReporter =
    void Function(ErrorSource source, FlutterErrorDetails details);

abstract final class GlobalExceptionHandler {
  /// Call once, before creating the Flutter binding. Both the normal and
  /// fallback runApp calls must run in the same zone as the binding.
  static Future<void> run(
    Future<void> Function() start, {
    required VoidCallback onStartupFailure,
    ErrorReporter report = _log,
  }) {
    void notify(ErrorSource source, FlutterErrorDetails details) {
      try {
        report(source, details);
      } catch (_) {
        // Calling the same reporter again would cause a recursive failure.
        debugPrint('Unable to report ${source.name} error');
      }
    }

    void capture(ErrorSource source, Object error, StackTrace stack) {
      notify(
        source,
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'app ${source.name}',
        ),
      );
    }

    return runZonedGuarded<Future<void>>(() async {
      FlutterError.onError = (details) =>
          notify(ErrorSource.framework, details);
      PlatformDispatcher.instance.onError = (error, stack) {
        capture(ErrorSource.platform, error, stack);
        return true;
      };
      try {
        await start();
      } catch (error, stack) {
        capture(ErrorSource.startup, error, stack);
        // A failed Future cannot cross the guarded error zone back to main.
        Zone.current.runGuarded(onStartupFailure);
      }
    }, (error, stack) => capture(ErrorSource.zone, error, stack))!;
  }

  static void _log(ErrorSource source, FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    } else if (!details.silent) {
      debugPrint(
        'Unhandled ${source.name} error (${details.exception.runtimeType})',
      );
    }
  }
}
