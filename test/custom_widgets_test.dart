// ignore_for_file: avoid_relative_lib_imports

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/app.dart';
import '../lib/common/service/lang/translation_service.dart';
import '../lib/common/theme/app_colors.dart';
import '../lib/common/widgets/button/custom_button.dart';
import '../lib/common/widgets/popup/custom_popup.dart';

void main() {
  testWidgets('disabled button blocks taps and removes the active gradient', (
    tester,
  ) async {
    final previous = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(() => GoogleFonts.config.allowRuntimeFetching = previous);
    var calls = 0;
    Widget button(bool disabled) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 240,
          child: CustomButton.common(
            title: 'Submit',
            disableButton: disabled,
            maxLine: 2,
            onTap: () => calls++,
          ),
        ),
      ),
    );
    BoxDecoration decoration() {
      final box = find
          .ancestor(of: find.text('Submit'), matching: find.byType(Container))
          .first;
      return tester.widget<Container>(box).decoration! as BoxDecoration;
    }

    await tester.pumpWidget(button(true));
    await tester.tap(find.text('Submit'));
    expect(calls, 0);
    expect(decoration().gradient, isNull);
    expect(decoration().color, AppColor.colorDisableButton);
    expect(tester.widget<Text>(find.text('Submit')).maxLines, 2);

    await tester.pumpWidget(button(false));
    expect(decoration().gradient, isNotNull);
    await tester.tap(find.text('Submit'));
    expect(calls, 1);
  });

  group('CustomPopup.onlyText', () {
    final popup = GlobalPopupController.instance;
    tearDown(() {
      popup.dismiss();
      Get.reset();
    });

    Future<void> mount(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: App.builder,
          localizationsDelegates: TranslationService.delegates,
          supportedLocales: TranslationService.supportedLocales,
          locale: TranslationService.fallbackLocaleVi,
          home: const Scaffold(body: Text('Home')),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('can be called before the root navigator is ready', (
      tester,
    ) async {
      await CustomPopup.onlyText(
        title: 'Early',
        message: '',
        titleButton: 'OK',
      );
      expect(popup.isShowing, isFalse);
    });

    testWidgets(
      'shows the supplied text, ignores outside taps and closes on action',
      (tester) async {
        await mount(tester);
        var calls = 0;
        await CustomPopup.onlyText(
          title: 'Xác nhận',
          message: 'Bạn muốn tiếp tục?',
          titleButton: 'Tiếp tục',
          onTap: () => calls++,
        );
        await tester.pumpAndSettle();
        expect(find.text('Xác nhận'), findsOneWidget);
        expect(find.text('Bạn muốn tiếp tục?'), findsOneWidget);
        await tester.tapAt(const Offset(8, 8));
        await tester.pumpAndSettle();
        expect(calls, 0);
        expect(popup.isShowing, isTrue);

        await tester.tap(find.text('Tiếp tục'));
        await tester.pumpAndSettle();
        expect(calls, 1);
        expect(find.text('Xác nhận'), findsNothing);
        expect(popup.isShowing, isFalse);
      },
    );

    testWidgets('retains the popup on action and allows dismissal outside', (
      tester,
    ) async {
      await mount(tester);
      var calls = 0;
      await CustomPopup.onlyText(
        title: 'Thông báo',
        message: 'Nội dung',
        titleButton: 'OK',
        autoHidePopupWhenTap: false,
        barrierDismissible: true,
        onTap: () => calls++,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Thông báo'), findsOneWidget);

      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(popup.isShowing, isFalse);
      expect(calls, 1);
    });

    testWidgets(
      'a lower priority popup cannot replace a higher priority popup',
      (tester) async {
        await mount(tester);
        await CustomPopup.onlyText(
          title: 'Important',
          message: '',
          titleButton: 'Close',
          priority: PopupPriority.high,
        );
        await CustomPopup.onlyText(
          title: 'Other',
          message: '',
          titleButton: 'OK',
        );
        await tester.pumpAndSettle();
        expect(find.text('Important'), findsOneWidget);
        expect(find.text('Other'), findsNothing);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(popup.isShowing, isFalse);
      },
    );

    testWidgets(
      'the action stays visible with a long message on a short screen',
      (tester) async {
        tester.view.physicalSize = const Size(640, 600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await mount(tester);
        await CustomPopup.onlyText(
          title: 'Notice',
          message: 'Message with several lines. ' * 40,
          titleButton: 'OK',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(popup.isShowing, isFalse);
      },
    );
  });
}
