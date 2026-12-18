import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const config = 'lib/common/service/security/security_config.dart';
  const gradle = 'android/app/build.gradle.kts';
  const project = 'ios/Runner.xcodeproj/project.pbxproj';
  late Directory root;
  File file(String path) => File('${root.path}/$path');

  setUp(() {
    root = Directory.systemTemp.createTempSync('bundle_id_');
    addTearDown(() => root.deleteSync(recursive: true));
    final namespace = RegExp(
      r'namespace\s*=\s*"([^"]+)"',
    ).firstMatch(File(gradle).readAsStringSync())![1]!;
    for (final path in [
      gradle,
      project,
      'android/app/src/main/kotlin/${namespace.replaceAll('.', '/')}/MainActivity.kt',
    ]) {
      file(path).parent.createSync(recursive: true);
      File(path).copySync(file(path).path);
    }
  });

  ProcessResult changeId(String id) => Process.runSync('dart', [
    File('tool/set_bundle_id.dart').absolute.path,
    id,
  ], workingDirectory: root.path);

  test('Đồng bộ ID chính, giữ ID phụ và thông tin ký khi đổi nhiều lần', () {
    file(config).parent.createSync(recursive: true);
    file(config).writeAsStringSync("""
  static const androidPackage = 'com.old.app';
  static const iosBundleIds = [
    'com.old.app',
    'com.old.other',
  ];
  static const iosTeamId = 'TEAM';
  static const androidCertificateHashes = ['HASH'];
""");
    final before = file(config).readAsStringSync();
    for (final id in [
      'com.example.first',
      'com.example.second',
      'com.example.second',
    ]) {
      final result = changeId(id);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      expect(
        file(config).readAsStringSync(),
        before.replaceAll('com.old.app', id),
      );
      expect(
        file(gradle).readAsStringSync(),
        contains('applicationId = "$id"'),
      );
      expect(
        file(project).readAsStringSync(),
        contains('PRODUCT_BUNDLE_IDENTIFIER = $id;'),
      );
    }
  });

  test('Vẫn đổi ID khi dự án đã gỡ security', () {
    final result = changeId('com.example.clean');
    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(file(config).existsSync(), isFalse);
  });

  test('Dừng trước khi sửa native nếu cấu hình security không hợp lệ', () {
    file(config).parent.createSync(recursive: true);
    file(config).writeAsStringSync('static const iosBundleIds = [];');
    expect(changeId('com.example.invalid').exitCode, isNot(0));
    for (final path in [gradle, project]) {
      expect(file(path).readAsStringSync(), File(path).readAsStringSync());
    }
  });
}
