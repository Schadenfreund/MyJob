import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/constants/app_constants.dart';
import 'package:myjob/models/job_application.dart';
import 'package:myjob/models/master_profile.dart';
import 'package:myjob/models/notes_data.dart';
import 'package:myjob/services/auto_backup_service.dart';
import 'package:myjob/services/backup_service.dart';
import 'package:myjob/services/safe_file.dart';
import 'package:myjob/services/settings_service.dart';
import 'package:myjob/services/storage_service.dart';
import 'package:myjob/utils/archive_utils.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late String userData;
  late Directory destination;
  final storage = StorageService.instance;

  File put(String path, String content) => File(p.join(userData, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    root = Directory.systemTemp.createTempSync('myjob_data');
    userData = p.join(root.path, 'UserData');
    for (final dir in ['applications', 'notes', 'profiles']) {
      Directory(p.join(userData, dir)).createSync(recursive: true);
    }
    destination = Directory(p.join(root.path, 'Backups'))..createSync();
    storage.userDataPathForTesting = userData;
  });
  tearDown(() => root.deleteSync(recursive: true));

  group('SafeFile', () {
    test('overlapping saves end with the last content', () async {
      final file = File(p.join(userData, 'a.json'));
      await Future.wait([
        for (var i = 0; i < 50; i++)
          SafeFile.writeString(file, jsonEncode({'n': i, 'x': 'y' * (50 - i)}))
      ]);
      expect(jsonDecode(file.readAsStringSync())['n'], 49);
      expect(Directory(userData).listSync().whereType<File>(), hasLength(1));
    });

    test('a failed save reports the error and does not block later ones',
        () async {
      final file = File(p.join(userData, 'missing', 'a.json'));
      await expectLater(SafeFile.writeString(file, '1'), throwsA(anything));
      file.parent.createSync();
      await SafeFile.writeString(file, '2');
      expect(file.readAsStringSync(), '2');
    });
  });

  test('an unreadable profile is kept when an empty one is saved over it',
      () async {
    final file = put('profiles/de/base_data.json', '{"profileSummary": "Wich');
    final loaded = await storage.profiles.load('de');
    expect(loaded.profileSummary, isEmpty);
    await storage.profiles.save(loaded);

    final copies = file.parent
        .listSync()
        .where((e) => e.path.endsWith('.unreadable'))
        .toList();
    expect(copies, hasLength(1));
    expect(File(copies.single.path).readAsStringSync(), contains('Wich'));
    expect(jsonDecode(file.readAsStringSync()), isA<Map<String, dynamic>>());
  });

  test('applications of older versions still load with their folder', () async {
    const folder = '2026-01-05_Mller GmbH_Dev mwd_abcd1234';
    put('applications/$folder/cv_data.json',
        '{"professionalSummary": "Hallo"}');
    put(
        'applications/abcd1234-old.json',
        jsonEncode({
          'id': 'abcd1234-old',
          'company': 'Müller GmbH',
          'position': 'Dev (m/w/d)',
          'status': 'applied',
          'contactPerson': 'Erika Muster',
          'folderPath': 'D:\\Alt\\MyJob\\UserData\\applications\\$folder',
        }));
    final loaded = (await storage.applications.loadAll()).single;
    expect(loaded.contactLastName, 'Muster');
    expect(p.basename(loaded.folderPath!), folder);
    final cv = await storage.applications.loadCvData(loaded.folderPath!);
    expect(cv!.professionalSummary, 'Hallo');

    await storage.applications.save(loaded);
    expect((await storage.applications.loadAll()).single.folderPath,
        loaded.folderPath);
  });

  test('a new application with an awkward name is saved and loaded', () async {
    final created = await storage.applications.cloneProfile(
      MasterProfile.empty('de'),
      JobApplication(
        id: '12345678-new',
        company: 'Foo\tBar ${'x' * 200}',
        position: 'Dev\n${'y' * 200}',
        baseLanguage: DocumentLanguage.de,
      ),
    );
    expect(Directory(created.folderPath!).existsSync(), isTrue);
    expect((await storage.applications.loadAll()).single.folderPath,
        created.folderPath);
  });

  test('notes survive difficult content and renames', () async {
    NoteItem note(String title) => NoteItem(
          id: 'note-1',
          title: title,
          description: 'a: "b"\n\t# c \\ d',
          type: NoteType.todo,
          createdAt: DateTime(2026),
          tags: ['#dringend', '2024', 'a: b'],
        );
    await storage.notes.save(note('Alt'));
    await storage.notes.save(note('Neu\t/${'z' * 300}'));
    final loaded = (await storage.notes.loadAll()).single;
    expect(loaded.title, startsWith('Neu\t/zzz'));
    expect(loaded.description, 'a: "b"\n\t# c \\ d');
    expect(loaded.tags, ['#dringend', '2024', 'a: b']);
  });

  group('interrupted restore', () {
    final service = BackupService.instance;
    String read(String path) => File(p.join(userData, path)).readAsStringSync();
    List<String> leftovers() => Directory(userData)
        .listSync()
        .map((e) => p.basename(e.path))
        .where((n) => n.startsWith('.'))
        .toList();

    test('before completion brings back the original data', () async {
      put(BackupService.restoreStateFile, 'replacing');
      put('.old_applications/a.json', 'original');
      put('applications/a.json', 'from backup');
      put('.old_settings.json', 'original');
      put('profiles/de/base_data.json', 'not touched yet');
      put('.restore_temp/profiles/de/base_data.json', 'from backup');
      await service.recoverInterruptedRestore();
      expect(read('applications/a.json'), 'original');
      expect(read('settings.json'), 'original');
      expect(read('profiles/de/base_data.json'), 'not touched yet');
      expect(leftovers(), isEmpty);
    });

    test('after completion keeps the restored data', () async {
      put(BackupService.restoreStateFile, 'committed');
      put('.old_applications/a.json', 'original');
      put('applications/a.json', 'from backup');
      await service.recoverInterruptedRestore();
      expect(read('applications/a.json'), 'from backup');
      expect(leftovers(), isEmpty);
    });

    test('of an older version only fills in what is missing', () async {
      put('.old_applications/a.json', 'original'); // applications/ is empty
      put('.old_settings.json', 'original');
      put('settings.json', 'newer');
      await service.recoverInterruptedRestore();
      expect(read('applications/a.json'), 'original');
      expect(read('settings.json'), 'newer');
      expect(read('.old_settings.json'), 'original');
    });

    test('is not assumed on a normal start', () async {
      put('applications/a.json', 'x');
      await service.recoverInterruptedRestore();
      expect(read('applications/a.json'), 'x');
    });

    test('works when the data path uses forward slashes', () async {
      put('applications/a.json', 'v1');
      final backup = await service.createBackup(destination.path);
      put('applications/a.json', 'v2');
      storage.userDataPathForTesting = userData.replaceAll(r'\', '/');
      await service.restoreBackup(backup!.path);
      expect(read('applications/a.json'), 'v1');
    });

    test('zip entries can only be extracted below the target', () {
      final root = p.join('C:', 'data');
      for (final name in ['../x', 'a/../../x', r'..\x', 'C:/x', '']) {
        expect(safeExtractionPath(root, name), isNull, reason: name);
      }
      expect(safeExtractionPath(root, 'a/Firma Inc..pdf'),
          p.join(root, 'a', 'Firma Inc..pdf'));
    });

    test('a rejected backup file changes nothing', () async {
      put('applications/a.json', 'current');
      put('.old_applications/a.json', 'stale');
      final broken = File(p.join(root.path, 'broken.zip'))
        ..writeAsStringSync('no zip');
      await expectLater(service.restoreBackup(broken.path), throwsA(anything));
      expect(read('applications/a.json'), 'current');
    });

    test('a normal restore leaves nothing behind', () async {
      put('applications/a.json', 'v1');
      final backup = await service.createBackup(destination.path);
      put('applications/a.json', 'v2');
      await service.restoreBackup(backup!.path);
      expect(read('applications/a.json'), 'v1');
      expect(leftovers(), ['.backup_safety']);
    });
  });

  group('backup', () {
    test('restores templates and pictures, and leaves them alone if absent',
        () async {
      put('settings.json', '{}');
      final template = put('cv_templates/t.json', 'v1');
      final withTemplate =
          await BackupService.instance.createBackup(destination.path);
      template.writeAsStringSync('v2');
      await BackupService.instance.restoreBackup(withTemplate!.path);
      expect(template.readAsStringSync(), 'v1');

      template.deleteSync();
      final other = Directory(p.join(root.path, 'Other'))..createSync();
      final without = await BackupService.instance.createBackup(other.path);
      put('cv_templates/t.json', 'v3');
      await BackupService.instance.restoreBackup(without!.path);
      expect(template.readAsStringSync(), 'v3');
    });

    test('automatic backups are due, versioned, pruned and restorable',
        () async {
      put('settings.json', '{}');
      put('applications/a.json', '{"id": "1"}');
      final settings = SettingsService();
      var now = DateTime(2030, 1, 1, 9);
      final service = AutoBackupService(
        settings,
        now: () => now,
        createBackup: (target) async {
          final file = await BackupService.instance
              .createBackup(target, prefix: AutoBackupService.filePrefix);
          final stamp = now.toIso8601String().split('.').first;
          return file!.rename(p.join(target,
              '${AutoBackupService.filePrefix}${stamp.replaceAll(':', '-')}.zip'));
        },
      );
      addTearDown(service.dispose);
      List<String> names() =>
          destination.listSync().map((e) => p.basename(e.path)).toList()
            ..sort();
      final foreign = File(p.join(destination.path, 'MyJob_Backup_mine.zip'))
        ..writeAsStringSync('keep');

      expect(await service.runIfDue(), isFalse, reason: 'off by default');
      await settings.setBackupPath(destination.path);
      await settings.setAutoBackup(enabled: true, keepCount: 2);

      expect(await service.runIfDue(), isTrue);
      expect(await service.runIfDue(), isFalse, reason: 'same day');

      now = DateTime(2030, 1, 2, 8);
      expect(await service.runIfDue(), isFalse, reason: 'nothing changed');

      for (var day = 2; day <= 4; day++) {
        now = DateTime(2030, 1, day, 8);
        put('applications/a.json', '{"id": "$day"}')
            .setLastModifiedSync(now.subtract(const Duration(minutes: 5)));
        expect(await service.runIfDue(), isTrue, reason: 'day $day');
      }
      expect(service.error, isNull);
      expect(foreign.existsSync(), isTrue);
      expect(names(), [
        'MyJob_AutoBackup_2030-01-03T08-00-00.zip',
        'MyJob_AutoBackup_2030-01-04T08-00-00.zip',
        'MyJob_Backup_mine.zip',
      ]);

      put('applications/a.json', 'broken');
      await BackupService.instance
          .restoreBackup(p.join(destination.path, names()[1]));
      expect(
          File(p.join(userData, 'applications', 'a.json')).readAsStringSync(),
          '{"id": "4"}');
    });

    test('a failing backup is reported and removes nothing', () async {
      final settings = SettingsService();
      await settings.setBackupPath(destination.path);
      await settings.setAutoBackup(enabled: true, keepCount: 1);
      final old = File(
          p.join(destination.path, 'MyJob_AutoBackup_2020-01-01T08-00-00.zip'))
        ..writeAsStringSync('old');
      final service =
          AutoBackupService(settings, createBackup: (_) async => null);
      addTearDown(service.dispose);
      expect(await service.runIfDue(), isFalse);
      expect(service.error, isNotNull);
      expect(old.existsSync(), isTrue);
    });

    test('settings remember the automatic backup', () async {
      await SettingsService()
          .setAutoBackup(enabled: true, intervalDays: 7, keepCount: 20);
      final loaded = SettingsService();
      await loaded.loadSettings();
      expect(loaded.autoBackupEnabled, isTrue);
      expect(loaded.autoBackupIntervalDays, 7);
      expect(loaded.autoBackupKeepCount, 20);
    });
  });
}
