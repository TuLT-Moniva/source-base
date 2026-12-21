import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  File file(String path) => File('${root.path}/$path');
  void write(String path, String text) {
    file(path).parent.createSync(recursive: true);
    file(path).writeAsStringSync(text);
  }

  ProcessResult doctor({bool release = false}) => Process.runSync('dart', [
    File('tool/doctor.dart').absolute.path,
    if (release) '--release',
  ], workingDirectory: root.path);

  setUp(() {
    root = Directory.systemTemp.createTempSync('doctor_');
    addTearDown(() => root.deleteSync(recursive: true));
    // Chỉ sao chép file cấu hình cần thiết. Không đọc khóa ký trên máy.
    for (final path in [
      'pubspec.yaml',
      'pubspec.lock',
      '.dart_tool/package_config.json',
      'android/app/build.gradle.kts',
      'android/app/src/main/AndroidManifest.xml',
      'android/gradle/wrapper/gradle-wrapper.properties',
      'ios/Runner/Info.plist',
      'ios/Runner.xcodeproj/project.pbxproj',
      'assets/icon/icon.png',
      'lib/main_dev.dart',
      'lib/main_prod.dart',
      for (final env in ['dev', 'prod']) ...[
        'ios/Runner.xcodeproj/xcshareddata/xcschemes/$env.xcscheme',
        for (final mode in ['Debug', 'Profile', 'Release'])
          'ios/Flutter/$mode-$env.xcconfig',
      ],
      for (final folder in [
        'android/app/src/main/kotlin',
        'android/app/src/main/res',
        'ios/Runner/Assets.xcassets/AppIcon.appiconset',
      ])
        for (final entry in Directory(
          folder,
        ).listSync(recursive: true).whereType<File>())
          entry.path,
    ]) {
      file(path).parent.createSync(recursive: true);
      File(path).copySync(file(path).path);
    }
    write('lib/bootstrap.dart', '// await Firebase.initializeApp();');
    write('lib/app.dart', '// unawaited(initSecurity());');
  });

  test('Cho phép thiếu khóa khi dev và bỏ qua module đã gỡ', () {
    final result = doctor();
    expect(result.exitCode, 0, reason: result.stdout.toString());
    expect(result.stdout, contains('[SKIP] Security'));
    expect(result.stdout, contains('[SKIP] Firebase'));
    expect(result.stdout, contains('[WARN] Thiếu android/key.properties'));
  });

  test('Thiếu khóa là lỗi release', () {
    final result = doctor(release: true);
    expect(result.exitCode, 1);
    expect(result.stdout, contains('[FAIL] Thiếu android/key.properties'));
  });

  test('Báo nhiều lỗi cùng lúc và không ghi đè cấu hình', () {
    write('lib/app.dart', 'unawaited(initSecurity());');
    const security = 'lib/common/service/security/security_config.dart';
    const sample = """
static const androidPackage = 'invalid';
static const iosBundleIds = ['invalid'];
""";
    write(security, sample);
    write(
      'ios/Flutter/Release-prod.xcconfig',
      'FLUTTER_TARGET = lib/main_dev.dart',
    );
    write('android/key.properties', 'keyPassword=private-test-value');
    final result = doctor();
    expect(result.exitCode, 1);
    expect(result.stdout, contains('[FAIL] ID Security'));
    expect(result.stdout, contains('[FAIL] Entrypoint và scheme prod'));
    expect(result.stdout, isNot(contains('private-test-value')));
    expect(file(security).readAsStringSync(), sample);
  });
}
