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

final Step versionStep = (
  label: 'Version app',
  current: () => readSetting(
    'pubspec.yaml',
    RegExp(r'''^version:[ \t]*["']?([^\s"'#]+)''', multiLine: true),
  ),
  validate: (s) => version.validVersion(s)
      ? null
      : 'Dùng dạng 1.0.0+10001, số build từ 1 đến 2100000000.',
  apply: (s) async => version.main([s]),
);

final Step logoStep = (
  label: 'Logo app (đường dẫn PNG)',
  current: () => logo.logoConfig.imagePath!,
  validate: logo.validateLogo,
  apply: (s) => logo.main([s]),
);

final steps = <Step>[
  (
    label: 'Tên app',
    current: currentName,
    validate: name.validateName,
    apply: (s) async => name.main([s]),
  ),
  logoStep,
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
  versionStep,
];

const back = ':back';

String? prompt(String message) {
  while (true) {
    stdout.write(message);
    try {
      return stdin.readLineSync()?.trim();
    } on FormatException {
      stderr.writeln(
        'Không đọc được ký tự trong dòng vừa nhập. Vui lòng nhập lại.',
      );
    }
  }
}

String? promptLogo(String current, String? draft) {
  final directory = Directory('assets/logo');
  final files = directory.existsSync()
      ? directory
            .listSync()
            .whereType<File>()
            .where((file) => file.path.toLowerCase().endsWith('.png'))
            .toList()
      : <File>[];
  files.sort((a, b) => a.path.compareTo(b.path));
  stdout.writeln('Logo hiện tại: $current');
  for (var i = 0; i < files.length; i++) {
    stdout.writeln('${i + 1}. ${files[i].path}');
  }
  if (files.isEmpty) stdout.writeln('Chưa có PNG trong assets/logo.');
  final suggested = draft ?? (files.length == 1 ? files.single.path : null);
  final hint = suggested == null ? 'giữ nguyên' : 'chọn $suggested';
  final input = prompt(
    'Chọn số hoặc nhập đường dẫn PNG (Enter để $hint, 0 để giữ logo hiện tại, :back để quay lại): ',
  );
  if (input == null || input == back) return input;
  if (input.isEmpty) return suggested ?? '';
  if (input == '0') return '';
  final number = int.tryParse(input);
  if (number != null && number >= 1 && number <= files.length) {
    return files[number - 1].path;
  }
  return input;
}

String? promptVersion(String current, String? draft) {
  final parts = current.split('+');
  final build = parts.length == 2 ? int.tryParse(parts.last) : null;
  final canBump =
      version.validVersion(current) &&
      build != null &&
      build % 100 != 99 &&
      build < 2100000000;
  final next = canBump ? '${parts.first}+${build + 1}' : null;
  stdout.writeln('Version hiện tại: $current');
  if (draft != null) stdout.writeln('Đang chọn: $draft (Enter để giữ)');
  while (true) {
    stdout.writeln(
      '1. Tăng build ${next == null ? "(chọn 2 hoặc 3 để tiếp tục)" : "→ $next"}\n2. Đổi phiên bản app\n3. Nhập đầy đủ\n0. Quay lại',
    );
    final choice = prompt('Chọn 0–3 (Enter để giữ): ');
    if (choice == '0') return back;
    if (choice == null || choice.isEmpty || choice == back) return choice;
    switch (choice) {
      case '1':
        if (next != null) return next;
        continue;
      case '2':
        final release = prompt(
          'Phiên bản mới, ví dụ 1.0.1 (:back để quay lại): ',
        );
        if (release == back) continue;
        if (release == null || release.isEmpty) return release;
        final digits = release
            .replaceAll('.', '')
            .replaceFirst(RegExp(r'^0+'), '');
        final candidate = '$release+${digits}01';
        final normalized = digits.isEmpty ? '$release+1' : candidate;
        if (release != parts.first &&
            version.validVersion(normalized) &&
            (build == null || int.parse(normalized.split('+').last) > build)) {
          return normalized;
        }
        stderr.writeln(
          'Cần phiên bản mới dạng X.Y.Z có số build tự tạo lớn hơn hiện tại. Chọn 3 để đặt build riêng.',
        );
      case '3':
        final full = prompt(
          'Version đầy đủ, ví dụ 1.0.0+10008 (:back để quay lại): ',
        );
        if (full == back) continue;
        if (full == null || full.isEmpty || version.validVersion(full)) {
          return full;
        }
        stderr.writeln('Dùng dạng X.Y.Z+BUILD với build từ 1 đến 2100000000.');
      default:
        stderr.writeln('Hãy chọn từ 0 đến 3.');
    }
  }
}

Future<void> main() async {
  try {
    if (!File('pubspec.yaml').existsSync()) {
      throw const FormatException('Hãy chạy từ thư mục gốc project.');
    }
    stdout.writeln('Nhập :back để quay lại một bước.');
    while (true) {
      stdout.writeln(
        '1. Setup app lần đầu\n2. Đổi tên app\n3. Đổi logo app\n4. Đổi application ID / bundle ID\n5. Cập nhật version app\n0. Thoát',
      );
      final line = prompt('Chọn 0–5: ');
      if (line == null || line == '0') return;
      final choice = int.tryParse(line);
      if (choice == null || choice < 1 || choice > 5) continue;
      final selected = choice == 1 ? steps : [steps[choice - 2]];
      final changes = <Step, String>{};
      var index = 0;
      while (index >= 0) {
        if (index == selected.length) {
          if (changes.isEmpty) {
            stdout.writeln('Giữ nguyên cấu hình.');
            return;
          }
          for (final entry in changes.entries) {
            stdout.writeln('${entry.key.label}: ${entry.value}');
          }
          final answer = prompt('Áp dụng các thay đổi? [y/N/:back]: ');
          if (answer == back) {
            index--;
            continue;
          }
          if (answer?.toLowerCase() != 'y') return;
          for (final entry in changes.entries) {
            await entry.key.apply(entry.value);
            if (exitCode != 0) {
              stderr.writeln(
                'Đã dừng tại bước ${entry.key.label}. Các bước trước đã được áp dụng.',
              );
              return;
            }
          }
          return;
        }

        final step = selected[index];
        final current = step.current();
        final draft = changes[step];
        final String? value;
        if (step == logoStep) {
          value = promptLogo(current, draft);
        } else if (step == versionStep) {
          value = promptVersion(current, draft);
        } else {
          value = prompt(
            '${step.label} [${draft ?? current}] (Enter để giữ, :back để quay lại): ',
          );
        }
        if (value == null) return;
        if (value == back) {
          index--;
          continue;
        }
        if (step == logoStep && value.isEmpty) changes.remove(step);
        if (value.isNotEmpty) {
          final error = step.validate(value);
          if (error != null) {
            stderr.writeln(error);
            continue;
          }
          changes[step] = value;
        }
        index++;
      }
    }
  } on Exception catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
