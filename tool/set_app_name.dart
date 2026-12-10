import 'dart:convert';
import 'dart:io';

final manifest = File('android/app/src/main/AndroidManifest.xml');
final appLabel = RegExp(r'(<application\b[^>]*?\sandroid:label=")([^"]*)(")');

String? validateName(String name) {
  if (name.trim().isEmpty ||
      RegExp(r'[\x00-\x1f]').hasMatch(name) ||
      name.startsWith('@') ||
      name.startsWith('?') ||
      name.contains(r'${') ||
      name.contains(r'$(')) {
    return 'Dùng tên hiển thị dạng văn bản, ví dụ Moniva Shop.';
  }
  return null;
}

void main(List<String> args) {
  try {
    if (args.length != 1) {
      throw const FormatException('dart tool/set_app_name.dart "Moniva Shop"');
    }
    final name = args.single.trim();
    final error = validateName(name);
    if (error != null) throw FormatException(error);
    final escaped = const HtmlEscape().convert(name);
    final plist = File('ios/Runner/Info.plist');
    final android = manifest.readAsStringSync();
    final ios = plist.readAsStringSync();
    String replace(String input, RegExp pattern) {
      if (pattern.allMatches(input).length != 1) {
        throw FormatException(
          'Thiếu hoặc trùng khai báo tên app: ${pattern.pattern}',
        );
      }
      return input.replaceFirstMapped(pattern, (m) => '${m[1]}$escaped${m[3]}');
    }

    final newAndroid = replace(android, appLabel);
    var newIos = ios;
    for (final key in ['CFBundleDisplayName', 'CFBundleName']) {
      newIos = replace(
        newIos,
        RegExp('(<key>$key</key>\\s*<string>)([^<]*)(</string>)'),
      );
    }
    if (newIos != ios) plist.writeAsStringSync(newIos);
    if (newAndroid != android) manifest.writeAsStringSync(newAndroid);
    stdout.writeln('Tên app Android và iOS: $name');
  } on Exception catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  }
}
