import 'dart:io';

String replaceOnce(String text, RegExp pattern, String Function(Match) update) {
  if (pattern.allMatches(text).length != 1) {
    throw FormatException('Expected one match for ${pattern.pattern}');
  }
  return text.replaceFirstMapped(pattern, update);
}

String updateIosTarget(String project, String target, String id) {
  // Resolve target membership even when Runner and RunnerTests share an old ID.
  final configurations = RegExp(
    'Build configuration list for PBXNativeTarget "${RegExp.escape(target)}" '
    r'\*/ = \{\s*isa = XCConfigurationList;\s*buildConfigurations = \(([^)]*)\);',
  ).firstMatch(project);
  final references = configurations == null
      ? <String>[]
      : RegExp(
          r'([A-Fa-f0-9]{24})\s*/\*',
        ).allMatches(configurations[1]!).map((match) => match[1]!).toList();
  if (references.isEmpty) {
    throw FormatException('Missing build configurations for $target');
  }
  for (final reference in references) {
    final block = RegExp(
      '$reference '
      r'/\*[^\n]*\*/ = \{\s*isa = XCBuildConfiguration;.*?^\t\t\};',
      multiLine: true,
      dotAll: true,
    );
    project = replaceOnce(project, block, (match) {
      return replaceOnce(
        match[0]!,
        RegExp(
          r'^(\s*PRODUCT_BUNDLE_IDENTIFIER\s*=\s*)[^;\n]+;',
          multiLine: true,
        ),
        (setting) => '${setting[1]}$id;',
      );
    });
  }
  return project;
}

final validId = RegExp(r'^[a-zA-Z][a-zA-Z0-9]*(\.[a-zA-Z][a-zA-Z0-9]*)+$');

// ID đầu tiên là ID chính của Runner. Giữ nguyên các ID phụ và thông tin ký.
String updateSecurityConfig(String source, String id) {
  String replaceId(String text, String declaration) => replaceOnce(
    text,
    RegExp(
      r'^([ \t]*static\s+const\s+' + declaration + r'''\s*)(['"])[\w.-]+\2''',
      multiLine: true,
    ),
    (match) => '${match[1]}${match[2]}$id${match[2]}',
  );

  final android = replaceId(source, r'(?:String\s+)?androidPackage\s*=');
  return replaceId(
    android,
    r'(?:List<String>\s+)?iosBundleIds\s*=\s*(?:<String>\s*)?\[',
  );
}

void main(List<String> arguments) {
  if (arguments.length != 1 || !validId.hasMatch(arguments.single)) {
    stderr.writeln('Usage: dart tool/set_bundle_id.dart com.example.myapp');
    exitCode = 64;
    return;
  }

  final id = arguments.single;
  final android = File('android/app/build.gradle.kts');
  final ios = File('ios/Runner.xcodeproj/project.pbxproj');
  try {
    final gradle = android.readAsStringSync();
    final project = ios.readAsStringSync();
    final namespace = RegExp(
      r'^(\s*namespace\s*=\s*)"([A-Za-z_][\w]*(?:\.[A-Za-z_][\w]*)*)"',
      multiLine: true,
    );
    final renamedNamespace = replaceOnce(
      gradle,
      namespace,
      (match) => '${match[1]}"$id"',
    );
    final oldNamespace = namespace.firstMatch(gradle)![2]!;
    final newGradle = replaceOnce(
      renamedNamespace,
      RegExp(r'^(\s*applicationId\s*=\s*)"[^"\n]+"', multiLine: true),
      (match) => '${match[1]}"$id"',
    );
    final runner = updateIosTarget(project, 'Runner', id);
    final newProject = updateIosTarget(
      runner,
      'RunnerTests',
      '$id.RunnerTests',
    );

    File activityFile(String package) => File(
      'android/app/src/main/kotlin/${package.replaceAll('.', '/')}/MainActivity.kt',
    );
    final original = activityFile(oldNamespace);
    final destination = activityFile(id);
    final move = original.path != destination.path && original.existsSync();
    if (move &&
        destination.existsSync() &&
        !FileSystemEntity.identicalSync(original.path, destination.path)) {
      throw FileSystemException('Destination already exists', destination.path);
    }
    // A previous run may already have moved the file before updating Gradle.
    final activity = original.existsSync() ? original : destination;
    final kotlin = activity.readAsStringSync();
    final newKotlin = replaceOnce(
      kotlin,
      RegExp(r'^(\s*package[ \t]+)([\w.]+)', multiLine: true),
      (match) {
        if (match[2] != oldNamespace && match[2] != id) {
          throw FormatException('Unexpected MainActivity package: ${match[2]}');
        }
        return '${match[1]}$id';
      },
    );

    // Kiểm tra trước khi di chuyển MainActivity hoặc ghi thay đổi native.
    final security = File('lib/common/service/security/security_config.dart');
    final config = security.existsSync() ? security.readAsStringSync() : null;
    final updated = config == null ? null : updateSecurityConfig(config, id);

    if (move) {
      destination.parent.createSync(recursive: true);
      original.renameSync(destination.path);
    }
    if (newKotlin != kotlin) destination.writeAsStringSync(newKotlin);
    if (newGradle != gradle) android.writeAsStringSync(newGradle);
    if (newProject != project) ios.writeAsStringSync(newProject);
    if (updated != null) {
      if (updated != config) security.writeAsStringSync(updated);
      stdout.writeln('Security Android / iOS: $id');
    }
    stdout.writeln(
      'Android / iOS Runner: $id\niOS RunnerTests: $id.RunnerTests',
    );
  } on Exception catch (error) {
    stderr.writeln('Could not set bundle ID: $error');
    exitCode = 1;
  }
}
