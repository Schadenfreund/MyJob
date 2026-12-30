@TestOn('windows')
library;

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/services/update_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late String app, content, backup;

  File put(String path, String text) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  String read(String name) => File(p.join(app, name)).readAsStringSync();

  setUp(() {
    // Quotes and umlauts in the path must not break the script
    root = Directory.systemTemp.createTempSync("myjob_upd_ü'x’");
    app = p.join(root.path, 'My Job');
    content = p.join(root.path, 'new');
    backup = p.join(root.path, 'old');
    for (final dir in [app, content]) {
      Directory(dir).createSync();
      // Any program that exits right away can stand in for the app
      File(r'C:\Windows\System32\whoami.exe')
          .copySync(p.join(dir, 'app_test.exe'));
    }
    put(p.join(app, 'a.dll'), 'old a');
    put(p.join(app, 'z.dll'), 'old z');
    put(p.join(app, 'UserData', 'settings.json'), 'mine');
    put(p.join(content, 'a.dll'), 'new version of a');
    put(p.join(content, 'z.dll'), 'new version of z');
    put(p.join(content, 'data', 'new.txt'), 'new');
    put(p.join(content, 'UserData', 'settings.json'), 'from the package');
  });
  tearDown(() async {
    // Windows releases the restarted program a moment after it ends
    for (var attempt = 1;; attempt++) {
      try {
        return root.deleteSync(recursive: true);
      } on FileSystemException {
        if (attempt == 20) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
  });

  Future<ProcessResult> update() {
    final script = put(
        p.join(root.path, 'update.ps1'),
        UpdateService.buildUpdaterScript(
          version: '9.9.9',
          contentPath: content,
          appDir: app,
          exeName: 'app_test.exe',
          backupPath: backup,
          logPath: p.join(root.path, 'update.log'),
          cleanUp: [content],
        ));
    final path = script.path.replaceAllMapped(
        RegExp("['’]"), (match) => '${match[0]}${match[0]}');
    return Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "Invoke-Expression (Get-Content -Raw -Encoding UTF8 -LiteralPath '$path')",
    ]);
  }

  String log() => File(p.join(root.path, 'update.log')).readAsStringSync();

  test('replaces the app, keeps UserData and cleans up', () async {
    final result = await update();
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(read('a.dll'), 'new version of a');
    expect(read(r'data\new.txt'), 'new');
    expect(read(r'UserData\settings.json'), 'mine');
    expect(log(), contains('Update complete'));
    expect(Directory(content).existsSync(), isFalse);
    expect(Directory(backup).existsSync(), isFalse);
  });

  test('puts the previous version back when a file is locked', () async {
    final locked = File(p.join(app, 'z.dll')).openSync(mode: FileMode.append)
      ..lockSync();
    final result = await update();
    locked.closeSync();
    expect(result.exitCode, 1);
    expect(read('a.dll'), 'old a');
    expect(read('z.dll'), 'old z');
    expect(read(r'UserData\settings.json'), 'mine');
  }, timeout: const Timeout(Duration(seconds: 60)));
}
