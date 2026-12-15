// ignore_for_file: avoid_relative_lib_imports

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/common/constants/app_key_local.dart';
import '../lib/common/service/privacy/privacy_mode.dart';
import '../lib/utils/stored/shared_preferences/get.dart';
import '../lib/utils/stored/shared_preferences/set.dart';

class _FailingPreferences extends Fake implements SharedPreferences {
  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  Future<void> reload() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('screen_protector');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.put(await SharedPreferences.getInstance());
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
    Get.reset();
  });

  test('Android defaults to on and restores the saved switch value', () async {
    await PrivacyMode.init();
    expect(PrivacyMode.isEnabled, isTrue);
    await PrivacyMode.off();
    expect(PrivacyMode.isEnabled, isFalse);
    await Get.find<SharedPreferences>().reload();
    await PrivacyMode.init();
    expect(PrivacyMode.isEnabled, isFalse);
    await PrivacyMode.on();
    expect(PrivacyMode.isEnabled, isTrue);
    expect(calls, [
      'protectDataLeakageOn',
      'protectDataLeakageOff',
      'protectDataLeakageOff',
      'protectDataLeakageOn',
    ]);
  });

  test(
    'privacy mode uses shared storage and respects older preferences',
    () async {
      final prefs = Get.find<SharedPreferences>();
      await prefs.setBool('moniva.storage.privacy-mode', false);
      await PrivacyMode.init();
      expect(PrivacyMode.isEnabled, isFalse);

      await PrivacyMode.on();
      expect(GetDataFromLocal.getBool(key: AppKeyLocal.keyPrivacyMode), isTrue);
      await PrivacyMode.init();
      expect(PrivacyMode.isEnabled, isTrue);

      await SetDataToLocal.setBool(
        key: AppKeyLocal.keyPrivacyMode,
        data: false,
      );
      await PrivacyMode.init();
      expect(PrivacyMode.isEnabled, isFalse);
    },
  );

  test('Android rejects a false result without changing the switch', () async {
    await PrivacyMode.init();
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    await expectLater(PrivacyMode.off(), throwsA(isA<PlatformException>()));
    expect(PrivacyMode.isEnabled, isTrue);
    expect(Get.find<SharedPreferences>().getKeys(), isEmpty);
  });

  test('failed preferences write restores protection and the switch', () async {
    await PrivacyMode.init();
    Get.replace<SharedPreferences>(_FailingPreferences());
    await expectLater(PrivacyMode.off(), throwsStateError);
    expect(PrivacyMode.isEnabled, isTrue);
    expect(calls, [
      'protectDataLeakageOn',
      'protectDataLeakageOff',
      'protectDataLeakageOn',
    ]);
  });

  test('iOS processes rapid switch changes in order', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await Future.wait([
      PrivacyMode.init(),
      PrivacyMode.setEnabled(false),
      PrivacyMode.setEnabled(true),
    ]);
    expect(calls, [
      'protectDataLeakageWithColor',
      'protectDataLeakageWithColorOff',
      'protectDataLeakageWithColor',
    ]);
    expect(PrivacyMode.isEnabled, isTrue);
  });

  test(
    'a failed platform call preserves the setting and allows retry',
    () async {
      await PrivacyMode.init();
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'unavailable');
      });
      await expectLater(PrivacyMode.off(), throwsA(isA<PlatformException>()));
      expect(PrivacyMode.isEnabled, isTrue);
      messenger.setMockMethodCallHandler(channel, (_) async => true);
      await PrivacyMode.init();
      expect(PrivacyMode.isEnabled, isTrue);
      await PrivacyMode.off();
      expect(PrivacyMode.isEnabled, isFalse);
    },
  );
}
