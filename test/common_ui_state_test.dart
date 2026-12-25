// ignore_for_file: avoid_relative_lib_imports

import 'package:dio/dio.dart' as dio;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/app.dart';
import '../lib/common/service/lang/translation_service.dart';
import '../lib/common/service/logger/http_inspector.dart';
import '../lib/common/widgets/common_ui_state.dart';
import '../lib/common/widgets/popup/custom_popup.dart';

Widget app(Widget child, {Locale locale = const Locale('en', 'US')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: TranslationService.supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('a popup requires an overlay and can use the GetX root', (
    tester,
  ) async {
    final popup = GlobalPopupController.instance;
    addTearDown(() => Get.reset());
    addTearDown(popup.dismiss);
    bool show(BuildContext context) =>
        popup.show(context: context, builder: (_) => const Text('Popup'));

    await tester.pumpWidget(const SizedBox.shrink());
    expect(show(tester.element(find.byType(SizedBox))), isFalse);
    expect(popup.isShowing, isFalse);

    await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
    expect(show(Get.context!), isTrue);
    await tester.pump();
    expect(find.text('Popup'), findsOneWidget);
    popup.dismiss();
    await tester.pump();
    expect(find.text('Popup'), findsNothing);
  });

  testWidgets('GetX app shows Material snackbars on the current scaffold', (
    tester,
  ) async {
    addTearDown(() => Get.reset());
    await tester.pumpWidget(
      GetMaterialApp(
        builder: App.builder,
        localizationsDelegates: TranslationService.delegates,
        home: const Scaffold(body: Text('Home')),
      ),
    );
    await tester.pumpAndSettle();
    final messenger = ScaffoldMessenger.of(tester.element(find.text('Home')));
    messenger.showSnackBar(const SnackBar(content: Text('Saved')));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    messenger.hideCurrentSnackBar();
    await tester.pumpAndSettle();
  });

  testWidgets('GetX opens inspector filters and dialogs in Vietnamese', (
    tester,
  ) async {
    addTearDown(() => Get.reset());
    addTearDown(() => HttpInspector.instance.filterByMethod('ALL'));
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        builder: App.builder,
        locale: TranslationService.fallbackLocaleVi,
        supportedLocales: TranslationService.supportedLocales,
        localizationsDelegates: TranslationService.delegates,
        home: HttpInspectorScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ALL').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('POST').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Áp dụng'));
    await tester.pumpAndSettle();
    expect(HttpInspector.instance.methodFilter, 'POST');

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thống kê'));
    await tester.pumpAndSettle();
    expect(find.text('Thống kê HTTP'), findsOneWidget);
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('only builds content on success and removes stale data', (
    tester,
  ) async {
    final state = UiState.loading.obs;
    var builds = 0;
    await tester.pumpWidget(
      app(
        Obx(
          () => CommonUiState(
            state: state.value,
            builder: (_) {
              builds++;
              return const Text('Order list');
            },
            emptyTitle: 'No orders',
            emptyMessage: 'Change your filters.',
          ),
        ),
      ),
    );
    expect(builds, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading…'), findsOneWidget);

    state.value = UiState.success;
    await tester.pumpAndSettle();
    expect(find.text('Order list'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    state.value = UiState.empty;
    await tester.pumpAndSettle();
    expect(find.text('Order list'), findsNothing);
    expect(find.text('No orders'), findsOneWidget);
    expect(find.text('Change your filters.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('retry delegates to the caller and shows the recovered content', (
    tester,
  ) async {
    var calls = 0;
    final state = UiState.error.obs;
    await tester.pumpWidget(
      app(
        Obx(
          () => CommonUiState(
            state: state.value,
            errorMessage: 'The order could not be loaded.',
            onRetry: () {
              calls++;
              state.value = UiState.success;
            },
            builder: (_) => const Text('Order details'),
          ),
        ),
      ),
    );
    expect(find.text('The order could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Order details'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets(
    'localizes offline and empty states and hides unavailable actions',
    (tester) async {
      const vi = Locale('vi', 'VN');
      Widget screen(UiState state) =>
          CommonUiState(state: state, builder: (_) => const SizedBox.shrink());
      await tester.pumpWidget(app(screen(UiState.offline), locale: vi));
      await tester.pumpAndSettle();
      expect(find.text('Không có kết nối mạng'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      await tester.pumpWidget(app(screen(UiState.empty), locale: vi));
      expect(find.text('Chưa có dữ liệu'), findsOneWidget);
      await tester.pumpWidget(app(screen(UiState.empty)));
      await tester.pumpAndSettle();
      expect(find.text('No data yet'), findsOneWidget);
    },
  );

  testWidgets('retry stays reachable with large text in a short viewport', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 235,
          height: 140,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: CommonUiState(
              state: UiState.offline,
              onRetry: () => retried = true,
              builder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  testWidgets(
    'inspector distinguishes no traffic from no matches and updates on response',
    (tester) async {
      final inspector = HttpInspector.instance;
      addTearDown(() {
        inspector.clearLogs();
        inspector.filterByStatus('ALL');
      });
      await tester.pumpWidget(app(HttpInspectorScreen()));
      expect(find.text('No HTTP requests yet'), findsOneWidget);
      final request = dio.RequestOptions(path: 'https://example.test/orders');
      inspector.filterByStatus('SUCCESS');
      inspector.logRequest(request);
      await tester.pumpAndSettle();
      expect(find.text('No matching requests'), findsOneWidget);
      expect(inspector.allCalls, hasLength(1));
      inspector.logResponse(
        dio.Response(requestOptions: request, statusCode: 200),
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching requests'), findsNothing);
      expect(find.byType(ListView), findsOneWidget);
      inspector.clearLogs();
      await tester.pumpAndSettle();
      expect(find.text('No HTTP requests yet'), findsOneWidget);
    },
  );

  test('inspector removes failed requests from the pending filter', () {
    final inspector = HttpInspector();
    final request = dio.RequestOptions(path: 'https://example.test/checkout');
    inspector.filterByStatus('PENDING');
    inspector.logRequest(request);
    expect(inspector.calls, hasLength(1));
    inspector.logError(dio.DioException(requestOptions: request));
    expect(inspector.calls, isEmpty);
    inspector.filterByStatus('ERROR');
    expect(inspector.calls.single.isError, isTrue);
    inspector.searchCalls('unrelated');
    expect(inspector.calls, isEmpty);
  });
}
