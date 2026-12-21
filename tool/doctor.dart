import 'dart:convert';
import 'dart:io';

import 'set_app_name.dart' as app;
import 'set_app_version.dart' as version;
import 'set_bundle_id.dart' as bundle;

void main(List<String> args) {
  if (args.isNotEmpty && (args.length != 1 || args.single != '--release')) {
    stdout.writeln('dart tool/doctor.dart [--release]');
    if (args.length != 1 || args.single != '--help') exitCode = 64;
    return;
  }
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Hãy chạy từ thư mục gốc dự án Flutter.');
    exitCode = 1;
    return;
  }
  final doctor = ProjectDoctor(release: args.contains('--release'));
  doctor.run();
  if (doctor.errors > 0) exitCode = 1;
}

String _read(String path) => File(path).readAsStringSync();

String _field(String text, RegExp pattern) {
  final match = pattern.firstMatch(text);
  if (match == null) throw const FormatException();
  return match[1]!;
}

class ProjectDoctor {
  ProjectDoctor({required this.release});

  final bool release;
  int errors = 0;
  int warnings = 0;
  int passed = 0;

  void _problem(String message, {bool warning = false}) {
    if (warning) {
      warnings++;
      stdout.writeln('[WARN] $message');
    } else {
      errors++;
      stdout.writeln('[FAIL] $message');
    }
  }

  // Tiếp tục kiểm tra các mục độc lập. Không in nội dung file hay mật khẩu.
  void _check(String label, void Function() action) {
    try {
      final before = errors + warnings;
      action();
      if (before != errors + warnings) return;
      passed++;
      stdout.writeln('[OK] $label');
    } on FileSystemException catch (e) {
      _problem('$label — không đọc được ${e.path ?? 'file'}');
    } on FormatException {
      _problem('$label — cấu hình thiếu hoặc không đồng bộ');
    }
  }

  void run() {
    stdout.writeln(
      'Kiểm tra dự án Flutter${release ? ' (Android release)' : ''}',
    );
    _check(
      'Flutter SDK và dependency (chạy flutter pub get nếu thiếu)',
      _dependencies,
    );
    _check(
      'Application ID, namespace, MainActivity và bundle ID',
      _identifiers,
    );
    _check('Tên app Android và iOS', _names);
    _check('Version và số build', _version);
    _check('Logo Android và iOS', _icons);
    for (final env in ['dev', 'prod']) {
      _check('Entrypoint và scheme $env', () => _environment(env));
    }
    _check('Cấu hình module tùy chọn', _optionalModules);
    if (release) {
      _check('Khóa ký release Android', _signing);
    } else if (!File('android/key.properties').existsSync()) {
      _problem(
        'Thiếu android/key.properties. Xem hướng dẫn ký release trong README.',
        warning: true,
      );
    } else {
      stdout.writeln(
        '[INFO] Có key.properties. Dùng --release để kiểm tra khóa.',
      );
    }
    stdout.writeln('\n$passed đạt • $warnings cảnh báo • $errors lỗi');
  }

  void _dependencies() {
    final raw = jsonDecode(_read('.dart_tool/package_config.json'));
    if (raw is! Map ||
        raw['packages'] is! List ||
        raw['flutterVersion'] is! String) {
      throw const FormatException();
    }
    final packages = (raw['packages'] as List)
        .whereType<Map>()
        .map((e) => e['name'])
        .toSet();
    final locked = RegExp(
      r'^  ([a-zA-Z_0-9]+):\s*$',
      multiLine: true,
    ).allMatches(_read('pubspec.lock')).map((m) => m[1]!);
    if (locked.isEmpty ||
        !packages.contains('flutter') ||
        !packages.containsAll(locked)) {
      throw const FormatException();
    }
    final sdk = raw['flutterVersion'] as String;
    stdout.writeln(
      'Flutter $sdk (pub get) • Dart ${Platform.version.split(' ').first}',
    );
    if (raw['generatorVersion'] != Platform.version.split(' ').first) {
      _problem(
        'SDK Dart đã đổi. Chạy lại flutter pub get --enforce-lockfile.',
        warning: true,
      );
    }
    if (sdk.startsWith('3.50.') &&
        _read(
          'android/gradle/wrapper/gradle-wrapper.properties',
        ).contains('gradle-8.14-')) {
      _problem(
        'Flutter $sdk không hỗ trợ Gradle 8.14. Dùng SDK theo README hoặc nâng Gradle và AGP.',
        warning: !release,
      );
    }
  }

  String get _gradle => _read('android/app/build.gradle.kts');
  String get _project => _read('ios/Runner.xcodeproj/project.pbxproj');
  String get _id => _field(
    _gradle,
    RegExp(r'^\s*applicationId\s*=\s*"([^"]+)"', multiLine: true),
  );

  void _identifiers() {
    final id = _id;
    if (!bundle.validId.hasMatch(id)) throw const FormatException();
    final namespace = _field(
      _gradle,
      RegExp(r'^\s*namespace\s*=\s*"([^"]+)"', multiLine: true),
    );
    final path = id.replaceAll('.', '/');
    final activity = _read('android/app/src/main/kotlin/$path/MainActivity.kt');
    final kotlin = _field(
      activity,
      RegExp(r'^\s*package\s+([\w.]+)', multiLine: true),
    );
    final project = _project;
    // Dùng chung quy tắc với CLI đổi ID, chỉ so sánh trong bộ nhớ.
    if (id != namespace ||
        id != kotlin ||
        bundle.updateIosTarget(project, 'Runner', id) != project ||
        bundle.updateIosTarget(project, 'RunnerTests', '$id.RunnerTests') !=
            project) {
      throw const FormatException();
    }
    stdout.writeln('ID chính: $id');
  }

  String _plist(String key) => _field(
    _read('ios/Runner/Info.plist'),
    RegExp('<key>$key</key>\\s*<string>([^<]+)</string>'),
  );

  void _names() {
    final name = app.appLabel
        .firstMatch(app.manifest.readAsStringSync())
        ?.group(2);
    if (name == null ||
        name.trim().isEmpty ||
        name != _plist('CFBundleDisplayName') ||
        name != _plist('CFBundleName')) {
      throw const FormatException();
    }
  }

  void _version() {
    final v = _field(
      _read('pubspec.yaml'),
      RegExp(r'''^version:[ \t]*["']?([^\s#'"]+)''', multiLine: true),
    );
    if (!version.validVersion(v) ||
        !_gradle.contains('versionCode = flutter.versionCode') ||
        !_gradle.contains('versionName = flutter.versionName') ||
        _plist('CFBundleShortVersionString') != r'$(FLUTTER_BUILD_NAME)' ||
        _plist('CFBundleVersion') != r'$(FLUTTER_BUILD_NUMBER)') {
      throw const FormatException();
    }
    stdout.writeln('Version: $v');
  }

  void _icons() {
    const folder = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final ios = jsonDecode(_read('$folder/Contents.json'));
    if (ios is! Map || ios['images'] is! List) throw const FormatException();
    final files = (ios['images'] as List)
        .whereType<Map>()
        .map((image) => image['filename'])
        .whereType<String>()
        .toSet();
    if (files.isEmpty) throw const FormatException();
    for (final path in [
      'assets/icon/icon.png',
      for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'])
        'android/app/src/main/res/mipmap-$density/ic_launcher.png',
      for (final file in files) '$folder/$file',
    ]) {
      if (File(path).lengthSync() == 0) throw const FormatException();
    }
  }

  void _environment(String env) {
    final target = 'lib/main_$env.dart';
    final scheme = _read(
      'ios/Runner.xcodeproj/xcshareddata/xcschemes/$env.xcscheme',
    );
    if (!_read(target).contains("bootstrap('$env')")) {
      throw const FormatException();
    }
    for (final mode in ['Debug', 'Profile', 'Release']) {
      if (!scheme.contains('"$mode-$env"') ||
          !_read(
            'ios/Flutter/$mode-$env.xcconfig',
          ).contains('FLUTTER_TARGET = $target')) {
        throw const FormatException();
      }
    }
  }

  void _optionalModules() {
    final enabled = RegExp(
      r'^\s*(?:unawaited\()?initSecurity\(\)',
      multiLine: true,
    );
    final securityEnabled = enabled.hasMatch(_read('lib/app.dart'));
    final config = securityEnabled
        ? _read('lib/common/service/security/security_config.dart')
        : '';
    final allOff = [
      'appIntegrity',
      'hooks',
      'debugger',
      'root',
      'bootloader',
    ].every((flag) => RegExp(flag + r'\s*=\s*false\s*;').hasMatch(config));
    if (!securityEnabled || allOff) {
      stdout.writeln('[SKIP] Security đã tắt.');
    } else {
      if (bundle.updateSecurityConfig(config, _id) != config) {
        _problem(
          'ID Security khác ID app. Chạy dart tool/set_bundle_id.dart $_id',
        );
      }
      if (RegExp(r'''watcherMail\s*=\s*['"]\s*['"]''').hasMatch(config)) {
        _problem(
          'Chưa có watcherMail. freeRASP sẽ bỏ qua khởi tạo.',
          warning: true,
        );
      } else if (RegExp(
        r'androidCertificateHashes\s*=\s*(?:<String>)?\[\s*\]',
      ).hasMatch(config)) {
        _problem(
          'Thiếu certificate hash. freeRASP sẽ bỏ qua Android.',
          warning: true,
        );
      }
    }
    if (!RegExp(
      r'^\s*(?:await\s+)?Firebase\.initializeApp\(',
      multiLine: true,
    ).hasMatch(_read('lib/bootstrap.dart'))) {
      stdout.writeln('[SKIP] Firebase chưa bật.');
    } else if (!File('lib/firebase_options.dart').existsSync() &&
        !(File('android/app/google-services.json').existsSync() &&
            File('ios/Runner/GoogleService-Info.plist').existsSync())) {
      _problem(
        'Kiểm tra lại cấu hình Firebase cho hai nền tảng.',
        warning: true,
      );
    }
  }

  void _signing() {
    if (!RegExp(
      r'^\s*signingConfig\s*=\s*signingConfigs.getByName\("release"\)',
      multiLine: true,
    ).hasMatch(_gradle)) {
      _problem('Android chưa dùng signingConfigs release.');
      return;
    }
    if (!File('android/key.properties').existsSync()) {
      _problem(
        'Thiếu android/key.properties. Xem hướng dẫn ký release trong README.',
        warning: false,
      );
      return;
    }
    final wrapper = Platform.isWindows ? 'gradlew.bat' : 'gradlew';
    if (!File('android/$wrapper').existsSync() ||
        !File('android/local.properties').existsSync()) {
      _problem(
        'Chạy Android debug một lần để tạo Gradle wrapper và local.properties.',
      );
      return;
    }
    try {
      final result = Process.runSync(
        Platform.isWindows ? wrapper : './$wrapper',
        [':app:verifyReleaseSigning'],
        workingDirectory: 'android',
        runInShell: Platform.isWindows,
      );
      if (result.exitCode == 0) {
        return;
      }
    } on ProcessException {
      // Không chuyển tiếp log Gradle có thể chứa thông tin máy build.
    }
    _problem(
      'Không xác minh được khóa. Chạy $wrapper :app:verifyReleaseSigning trong android/ để kiểm tra.',
    );
  }
}
