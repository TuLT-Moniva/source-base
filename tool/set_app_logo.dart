import 'dart:io';

import 'package:flutter_launcher_icons/config/config.dart';
import 'package:flutter_launcher_icons/logger.dart';
import 'package:flutter_launcher_icons/main.dart' as launcher;
import 'package:image/image.dart' as image;

Config get logoConfig =>
    Config.loadConfigFromPath('pubspec.yaml', '.') ??
    (throw const FormatException('Thiếu cấu hình flutter_launcher_icons.'));

String? validateLogo(String path) {
  try {
    if (image.decodePng(File(path).readAsBytesSync()) != null) return null;
  } on Exception {
    // Missing, unreadable and corrupt files share the same input prompt.
  } on RangeError {
    // Truncated PNG.
  }
  return 'Chọn đường dẫn tới một file PNG hợp lệ.';
}

Future<void> main(List<String> args) async {
  try {
    if (args.length != 1) {
      throw const FormatException('dart tool/set_app_logo.dart "logo.png"');
    }
    final source = File(args.single);
    final error = validateLogo(source.path);
    if (error != null) throw FormatException(error);
    final config = logoConfig;
    final target = File(
      config.imagePath ?? (throw const FormatException('Thiếu image_path.')),
    );
    final settings = config.toJson()..['image_path'] = source.absolute.path;
    await launcher.createIconsFromConfig(
      Config.fromJson(settings),
      FLILogger(false),
      '.',
    );
    target.parent.createSync(recursive: true);
    if (!target.existsSync() ||
        !FileSystemEntity.identicalSync(source.path, target.path)) {
      source.copySync(target.path);
    }
    stdout.writeln('Đã cập nhật logo Android và iOS từ ${source.path}.');
  } on Exception catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  }
}
