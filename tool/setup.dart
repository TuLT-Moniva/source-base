import 'dart:io';

import 'set_app_logo.dart' as logo;
import 'set_app_name.dart' as name;
import 'set_app_version.dart' as version;
import 'set_bundle_id.dart' as bundle;

typedef Step = ({
  String label,
  String Function() current,
  String? Function(String) validate,
  Future<void> Function(String) apply,
});

String readSetting(String path, RegExp pattern) {
  final value = pattern.firstMatch(File(path).readAsStringSync())?.group(1);
  if (value == null) {
    throw FormatException('Không đọc được cấu hình trong $path');
  }
  return value;
}

String currentName() {
  final value = name.appLabel
      .firstMatch(name.manifest.readAsStringSync())
      ?.group(2);
  if (value == null) throw const FormatException('Thiếu android:label.');
  return value
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&#x27;', "'")
      .replaceAll('&#x2F;', '/')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
}

final steps = <Step>[
  (
    label: 'Tên app',
    current: currentName,
    validate: name.validateName,
    apply: (s) async => name.main([s]),
  ),
  (
    label: 'Logo app (đường dẫn PNG)',
    current: () => logo.logoConfig.imagePath!,
    validate: logo.validateLogo,
    apply: (s) => logo.main([s]),
  ),
  (
    label: 'Application ID / bundle ID',
    current: () => readSetting(
      'android/app/build.gradle.kts',
      RegExp(r'applicationId\s*=\s*"([^"]+)"'),
    ),
    validate: (s) => bundle.validId.hasMatch(s)
        ? null
        : 'ID không hợp lệ. Ví dụ: com.moniva.myapp',
    apply: (s) async => bundle.main([s]),
  ),
  (
    label: 'Version app',
    current: () => readSetting(
      'pubspec.yaml',
      RegExp(r'''^version:[ \t]*["']?([^\s"'#]+)''', multiLine: true),
    ),
    validate: (s) => version.validVersion(s)
        ? null
        : 'Dùng dạng 1.0.0+10001, số build từ 1 đến 2100000000.',
    apply: (s) async => version.main([s]),
  ),
];

String? prompt(String message) {
  stdout.write(message);
  return stdin.readLineSync()?.trim();
}

Future<void> main() async {
  try {
    if (!File('pubspec.yaml').existsSync()) {
      throw const FormatException('Hãy chạy từ thư mục gốc project.');
    }
    stdout.writeln(
      '1. Setup app lần đầu\n2. Đổi tên app\n3. Đổi logo app\n4. Đổi application ID / bundle ID\n5. Cập nhật version app\n0. Thoát',
    );
    int? choice;
    while (choice == null || choice < 0 || choice > 5) {
      final line = prompt('Chọn 0–5: ');
      if (line == null) return;
      choice = int.tryParse(line);
    }
    if (choice == 0) return;
    final selected = choice == 1 ? steps : [steps[choice - 2]];
    final changes = <(Step, String)>[];
    for (final step in selected) {
      final current = step.current();
      while (true) {
        final value = prompt('${step.label} [$current] (Enter để giữ): ');
        if (value == null) return;
        if (value.isEmpty) break;
        final error = step.validate(value);
        if (error != null) {
          stderr.writeln(error);
          continue;
        }
        changes.add((step, value));
        break;
      }
    }
    if (changes.isEmpty) {
      stdout.writeln('Giữ nguyên cấu hình.');
      return;
    }
    for (final (step, value) in changes) {
      stdout.writeln('${step.label}: $value');
    }
    final answer = prompt('Áp dụng các thay đổi? [y/N]: ');
    if (answer?.toLowerCase() != 'y') return;
    for (final (step, value) in changes) {
      await step.apply(value);
      if (exitCode != 0) {
        stderr.writeln(
          'Đã dừng tại bước ${step.label}. Các bước trước đã được áp dụng.',
        );
        return;
      }
    }
  } on Exception catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
