import 'dart:io';

import 'package:yaml/yaml.dart';

/// Architectural isolation gate for pdd-global:
/// 1. Every directory in apps/* and packages/* must be registered in root pubspec.yaml.
/// 2. packages/* must NEVER depend on or import apps/*.
/// 3. apps/<A> must NEVER depend on or import apps/<B>.
void main() {
  final root = Directory.current;
  final rootPubspecFile = File('${root.path}/pubspec.yaml');
  if (!rootPubspecFile.existsSync()) {
    stderr.writeln('Run from pdd-global workspace root.');
    exit(2);
  }

  final rootYaml = loadYaml(rootPubspecFile.readAsStringSync()) as YamlMap;
  final workspaceEntries = (rootYaml['workspace'] as YamlList)
      .map((e) => e.toString())
      .toSet();

  final errors = <String>[];

  final packagesDir = Directory('${root.path}/packages');
  final appsDir = Directory('${root.path}/apps');

  final packageNames = <String, String>{};
  final appNames = <String, String>{};

  for (final dir in _childDirs(packagesDir)) {
    final rel = 'packages/${_basename(dir.path)}';
    if (!workspaceEntries.contains(rel)) {
      errors.add('Unregistered package in root pubspec.yaml: $rel');
    }
    final name = _readPubspecName(dir);
    if (name != null) packageNames[rel] = name;
  }

  for (final dir in _childDirs(appsDir)) {
    final rel = 'apps/${_basename(dir.path)}';
    if (!workspaceEntries.contains(rel)) {
      errors.add('Unregistered app in root pubspec.yaml: $rel');
    }
    final name = _readPubspecName(dir);
    if (name != null) appNames[rel] = name;
  }

  final allAppPkgNames = appNames.values.toSet();

  // Check packages/* never depend on or import any app
  for (final entry in packageNames.entries) {
    final dir = Directory('${root.path}/${entry.key}');
    final deps = _readPubspecDeps(dir);
    for (final dep in deps) {
      if (allAppPkgNames.contains(dep)) {
        errors.add('${entry.key} must not depend on app package "$dep"');
      }
    }
    for (final file in _dartFiles(dir)) {
      final text = file.readAsStringSync();
      for (final appPkg in allAppPkgNames) {
        if (text.contains("package:$appPkg/")) {
          errors.add('${file.path} imports app package "$appPkg"');
        }
      }
      if (text.contains('../apps/') || text.contains('/apps/')) {
        errors.add('${file.path} references apps/ via relative path');
      }
    }
  }

  // Check apps/<A> never depends on or imports apps/<B>
  for (final entry in appNames.entries) {
    final selfName = entry.value;
    final selfSlug = _basename(entry.key);
    final dir = Directory('${root.path}/${entry.key}');
    final otherApps = allAppPkgNames.where((n) => n != selfName).toSet();
    final otherSlugs = appNames.keys
        .map(_basename)
        .where((s) => s != selfSlug)
        .toSet();

    final deps = _readPubspecDeps(dir);
    for (final dep in deps) {
      if (otherApps.contains(dep)) {
        errors.add('${entry.key} must not depend on sibling app "$dep"');
      }
    }
    for (final file in _dartFiles(dir)) {
      final text = file.readAsStringSync();
      for (final otherPkg in otherApps) {
        if (text.contains("package:$otherPkg/")) {
          errors.add('${file.path} imports sibling app "$otherPkg"');
        }
      }
      for (final slug in otherSlugs) {
        if (text.contains('../$slug/')) {
          errors.add('${file.path} references sibling app "$slug"');
        }
      }
    }
  }

  if (errors.isNotEmpty) {
    for (final e in errors) {
      stderr.writeln('BOUNDARY ERROR: $e');
    }
    exit(1);
  }

  stdout.writeln(
    'OK: ${packageNames.length} shared packages, ${appNames.length} isolated country apps — zero boundary violations.',
  );
}

List<Directory> _childDirs(Directory parent) {
  if (!parent.existsSync()) return const [];
  return parent
      .listSync()
      .whereType<Directory>()
      .where((d) => File('${d.path}/pubspec.yaml').existsSync())
      .toList();
}

String _basename(String path) =>
    path.replaceAll(RegExp(r'/+$'), '').split('/').last;

String? _readPubspecName(Directory dir) {
  final f = File('${dir.path}/pubspec.yaml');
  if (!f.existsSync()) return null;
  final map = loadYaml(f.readAsStringSync()) as YamlMap;
  return map['name']?.toString();
}

Set<String> _readPubspecDeps(Directory dir) {
  final f = File('${dir.path}/pubspec.yaml');
  if (!f.existsSync()) return const {};
  final map = loadYaml(f.readAsStringSync()) as YamlMap;
  final result = <String>{};
  for (final key in ['dependencies', 'dev_dependencies']) {
    final section = map[key];
    if (section is YamlMap) {
      result.addAll(section.keys.map((k) => k.toString()));
    }
  }
  return result;
}

Iterable<File> _dartFiles(Directory dir) {
  final out = <File>[];
  for (final sub in ['lib', 'test']) {
    final d = Directory('${dir.path}/$sub');
    if (!d.existsSync()) continue;
    for (final entity in d.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        out.add(entity);
      }
    }
  }
  return out;
}
