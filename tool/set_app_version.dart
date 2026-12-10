import 'dart:io';

bool validVersion(String version) {
  final format = RegExp(
    r'^(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\+([1-9][0-9]{0,9})$',
  );
  final match = format.firstMatch(version);
  // Google Play caps versionCode at 2,100,000,000.
  return match != null && int.parse(match[1]!) <= 2100000000;
}

void main(List<String> arguments) {
  final version = arguments.length == 1 ? arguments.single : '';
  if (!validVersion(version)) {
    stderr.writeln('Usage: dart tool/set_app_version.dart 1.2.0+10201');
    stderr.writeln(
      'Use MAJOR.MINOR.PATCH+BUILD with BUILD from 1 to 2100000000.',
    );
    exitCode = 64;
    return;
  }

  final pubspec = File('pubspec.yaml');
  try {
    final contents = pubspec.readAsStringSync();
    final setting = RegExp(
      r'''^(version:[ \t]*)(["']?)[^\s#"'\r\n]+\2(?=[ \t]*(?:#.*)?\r?$)''',
      multiLine: true,
    );
    if (setting.allMatches(contents).length != 1) {
      throw const FormatException(
        'Expected one top-level version in pubspec.yaml.',
      );
    }
    final updated = contents.replaceFirstMapped(
      setting,
      (m) => '${m[1]}${m[2]}$version${m[2]}',
    );
    if (updated != contents) pubspec.writeAsStringSync(updated);
    stdout.writeln('Android and iOS app version: $version');
  } on Exception catch (error) {
    stderr.writeln('Could not update app version: $error');
    exitCode = 1;
  }
}
