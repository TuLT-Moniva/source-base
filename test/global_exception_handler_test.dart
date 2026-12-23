// ignore_for_file: avoid_relative_lib_imports

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/common/service/error/global_exception_handler.dart';
import '../lib/common/widgets/error_main.dart';

void main() {
  final dispatcher = PlatformDispatcher.instance;
  final reports = <(ErrorSource, FlutterErrorDetails)>[];
  final error = StateError('test failure');
  final stack = StackTrace.current;
  var failures = 0;

  setUp(() {
    final frameworkHandler = FlutterError.onError;
    final platformHandler = dispatcher.onError;
    addTearDown(() {
      FlutterError.onError = frameworkHandler;
      dispatcher.onError = platformHandler;
    });
    reports.clear();
    failures = 0;
    FlutterError.onError = null;
    dispatcher.onError = null;
  });

  Future<void> run(Future<void> Function() start) => GlobalExceptionHandler.run(
    start,
    onStartupFailure: () => failures++,
    report: (source, details) => reports.add((source, details)),
  );

  test('forwards the original framework diagnostics exactly once', () async {
    final details = FlutterErrorDetails(exception: error, stack: stack);
    await run(() async {});
    FlutterError.reportError(details);
    expect(reports.single, (ErrorSource.framework, details));
    expect(failures, 0);
  });

  test('handles root isolate errors and preserves the stack', () async {
    await run(() async {});
    expect(dispatcher.onError?.call(error, stack), isTrue);
    expect(reports.single.$1, ErrorSource.platform);
    expect(reports.single.$2.exception, same(error));
    expect(reports.single.$2.stack, same(stack));
    expect(failures, 0);
  });

  test('startup failure reports once and completes in the app zone', () async {
    late Zone startupZone;
    late Zone fallbackZone;
    await GlobalExceptionHandler.run(
      () async {
        startupZone = Zone.current;
        await Future<void>.error(error, stack);
      },
      onStartupFailure: () {
        failures++;
        fallbackZone = Zone.current;
      },
      report: (source, details) => reports.add((source, details)),
    ).timeout(const Duration(seconds: 2));

    expect(failures, 1);
    expect(fallbackZone, same(startupZone));
    expect(reports.single.$1, ErrorSource.startup);
    expect(reports.single.$2.exception, same(error));
    expect(reports.single.$2.stack, same(stack));
  });

  test(
    'catches detached async errors after startup without restarting',
    () async {
      final trigger = Completer<void>();
      final escaped = <Object>[];
      await runZonedGuarded(
        () => run(() async {
          unawaited(
            trigger.future.then<void>(
              (_) => Error.throwWithStackTrace(error, stack),
            ),
          );
        }),
        (e, _) => escaped.add(e),
      );
      trigger.complete();
      await Future<void>.delayed(Duration.zero);
      expect(escaped, isEmpty);
      expect(reports.single.$1, ErrorSource.zone);
      expect(reports.single.$2.exception, same(error));
      expect(reports.single.$2.stack, same(stack));
      expect(failures, 0);
    },
  );

  test('a broken reporter cannot prevent startup recovery', () async {
    await GlobalExceptionHandler.run(
      () => throw error,
      onStartupFailure: () => failures++,
      report: (_, _) => throw StateError('reporter failed'),
    ).timeout(const Duration(seconds: 1));
    expect(failures, 1);
  });

  test('a failed fallback is reported without hanging bootstrap', () async {
    final fallbackError = StateError('fallback failed');
    await GlobalExceptionHandler.run(
      () => throw error,
      onStartupFailure: () => throw fallbackError,
      report: (source, details) => reports.add((source, details)),
    ).timeout(const Duration(seconds: 1));
    expect(reports.map((entry) => entry.$2.exception), [error, fallbackError]);
  });

  testWidgets('startup recovery renders without an app or navigator', (
    tester,
  ) async {
    await tester.pumpWidget(const ErrorMainWidget());
    expect(find.text('Hãy đóng và mở lại ứng dụng.'), findsOneWidget);
  });
}
