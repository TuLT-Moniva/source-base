// ignore_for_file: avoid_relative_lib_imports

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart' show Permission;

import '../lib/common/service/lang/translation_service.dart';
import '../lib/common/service/permission/app_permission.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
  const device = MethodChannel('dev.fluttercommunity.plus/device_info');
  final calls = <MethodCall>[];
  late PermissionStatus current;
  late PermissionStatus response;
  Completer<void>? pause;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    current = PermissionStatus.denied;
    response = PermissionStatus.granted;
    pause = null;
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'checkPermissionStatus':
          return current.index;
        case 'requestPermissions':
          if (pause != null) await pause!.future;
          return {(call.arguments as List).single: response.index};
        case 'openAppSettings':
          return true;
        default:
          throw MissingPluginException();
      }
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(device, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'Đọc lại trạng thái sau khi người dùng đổi quyền, không tự hỏi',
    () async {
      expect(await AppPermission.camera.isAllowed, isFalse);
      current = PermissionStatus.granted;
      expect(await AppPermission.camera(), isTrue);
      current = PermissionStatus.restricted;
      expect(await AppPermission.camera.request(), PermissionStatus.restricted);
      expect(
        calls.every((call) => call.method == 'checkPermissionStatus'),
        isTrue,
      );
    },
  );

  test(
    'Chấp nhận ảnh giới hạn và thông báo tạm thời, giữ trạng thái chi tiết',
    () async {
      current = PermissionStatus.limited;
      expect(await AppPermission.photos(), isTrue);
      expect(await AppPermission.photos.status, PermissionStatus.limited);
      current = PermissionStatus.provisional;
      expect(await AppPermission.notification(), isTrue);
      expect(
        calls.every((call) => call.method == 'checkPermissionStatus'),
        isTrue,
      );
    },
  );

  test('Gộp yêu cầu trùng và xếp hàng các quyền khác nhau', () async {
    pause = Completer<void>();
    final results = Future.wait([
      AppPermission.camera(),
      AppPermission.camera(),
      AppPermission.microphone(),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(calls.length, 2);
    expect(calls.last.arguments, [Permission.camera.value]);
    pause!.complete();
    expect(await results, [true, true, true]);
    expect(calls.length, 4);
    expect(calls.last.arguments, [Permission.microphone.value]);
    response = PermissionStatus.denied;
    expect(await AppPermission.camera(), isFalse);
    expect(calls.length, 6);
  });

  test(
    'Từ chối vĩnh viễn không tự mở Cài đặt khi gọi không có context',
    () async {
      response = PermissionStatus.permanentlyDenied;
      expect(
        await AppPermission.location.request(),
        PermissionStatus.permanentlyDenied,
      );
      expect(calls.last.arguments, [Permission.locationWhenInUse.value]);
    },
  );

  test('Lỗi plugin không cấp quyền và không chặn lần gọi kế tiếp', () async {
    var errors = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (errors++ == 0) throw PlatformException(code: 'busy');
      return PermissionStatus.granted.index;
    });
    expect(await AppPermission.camera(), isFalse);
    expect(await AppPermission.camera(), isTrue);
  });

  test(
    'Android 12 dùng quyền đọc bộ nhớ và không hỏi thông báo runtime',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(
        device,
        (call) async => {
          'version': {
            'sdkInt': 32,
            'codename': 'REL',
            'incremental': '1',
            'release': '12',
            'previewSdkInt': 0,
          },
          for (final k
              in 'board bootloader brand device display fingerprint hardware host id manufacturer model product tags type'
                  .split(' '))
            k: 'test',
          'isPhysicalDevice': false,
          'isLowRamDevice': false,
          for (final k in [
            'freeDiskSize',
            'totalDiskSize',
            'physicalRamSize',
            'availableRamSize',
          ])
            k: 0,
        },
      );
      expect(await AppPermission.photos(), isTrue);
      expect(calls.last.arguments, [Permission.storage.value]);
      expect(
        await AppPermission.notification.request(),
        PermissionStatus.permanentlyDenied,
      );
      expect(calls.last.method, 'checkPermissionStatus');
    },
  );

  for (final vi in [true, false]) {
    testWidgets('Chỉ mở cài đặt sau khi xác nhận (${vi ? "vi" : "en"})', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = null;
      current = PermissionStatus.permanentlyDenied;
      addTearDown(() => Get.reset());
      await tester.pumpWidget(
        GetMaterialApp(
          locale: vi
              ? TranslationService.fallbackLocaleVi
              : TranslationService.fallbackLocaleEn,
          localizationsDelegates: TranslationService.delegates,
          supportedLocales: TranslationService.supportedLocales,
          home: const Scaffold(body: Text('test')),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.text('test'));
      final pending = AppPermission.camera(context);
      await tester.pumpAndSettle();
      expect(
        find.text(vi ? 'Quyền truy cập camera' : 'Camera access'),
        findsOneWidget,
      );
      expect(calls.length, 1);
      await tester.tap(find.text(vi ? 'Để sau' : 'Open settings'));
      await tester.pumpAndSettle();
      expect(await pending, isFalse);
      expect(
        calls.where((c) => c.method == 'openAppSettings').length,
        vi ? 0 : 1,
      );
    });
  }
}
