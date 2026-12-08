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
      : RegExp(r'([A-Fa-f0-9]{24})\s*/\*')
            .allMatches(configurations[1]!)
            .map((match) => match[1]!)
            .toList();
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

void main(List<String> arguments) {
  final validId = RegExp(r'^[a-zA-Z][a-zA-Z0-9]*(\.[a-zA-Z][a-zA-Z0-9]*)+$');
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
    final newGradle = replaceOnce(
      gradle,
      RegExp(r'^(\s*applicationId\s*=\s*)"[^"\n]+"', multiLine: true),
      (match) => '${match[1]}"$id"',
    );
    final runner = updateIosTarget(project, 'Runner', id);
    final newProject = updateIosTarget(
      runner,
      'RunnerTests',
      '$id.RunnerTests',
    );

    if (newGradle != gradle) android.writeAsStringSync(newGradle);
    if (newProject != project) ios.writeAsStringSync(newProject);
    stdout.writeln(
      'Android / iOS Runner: $id\niOS RunnerTests: $id.RunnerTests',
    );
  } on Exception catch (error) {
    stderr.writeln('Could not set bundle ID: $error');
    exitCode = 1;
  }
}
