import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'backup_service.dart';
import 'log_service.dart';
import 'settings_service.dart';
import 'storage_service.dart';

/// Creates versioned backups of UserData in the background while the app runs.
///
/// Checks shortly after startup, once an hour, and whenever the settings
/// change. A backup is due when the interval has passed since the newest
/// automatic backup in the destination and UserData changed since then. Only
/// files created by this service are ever removed.
class AutoBackupService extends ChangeNotifier {
  AutoBackupService(
    this._settings, {
    Future<String> Function()? userDataPath,
    Future<File?> Function(String destination)? createBackup,
    DateTime Function()? now,
  })  : _userDataPath =
            userDataPath ?? StorageService.instance.getUserDataPath,
        _createBackup = createBackup ??
            ((destination) => BackupService.instance
                .createBackup(destination, prefix: filePrefix)),
        _now = now ?? DateTime.now;

  static const String filePrefix = 'MyJob_AutoBackup_';
  static final RegExp _fileName = RegExp(
      '^$filePrefix(\\d{4}-\\d{2}-\\d{2})T(\\d{2})-(\\d{2})-(\\d{2})\\.zip\$');

  final SettingsService _settings;
  final Future<String> Function() _userDataPath;
  final Future<File?> Function(String destination) _createBackup;
  final DateTime Function() _now;

  Timer? _startTimer;
  Timer? _hourlyTimer;
  bool _isRunning = false;
  DateTime? _lastBackup;
  String? _error;

  bool get isRunning => _isRunning;

  /// Time of the newest automatic backup in the destination, if any.
  DateTime? get lastBackup => _lastBackup;

  /// Why the most recent attempt failed, or null.
  String? get error => _error;

  void start() {
    _settings.addListener(_scheduleCheck);
    _hourlyTimer = Timer.periodic(const Duration(hours: 1), (_) => runIfDue());
    _scheduleCheck();
  }

  void _scheduleCheck() {
    _startTimer?.cancel();
    _startTimer = Timer(const Duration(seconds: 5), runIfDue);
  }

  @override
  void dispose() {
    _settings.removeListener(_scheduleCheck);
    _startTimer?.cancel();
    _hourlyTimer?.cancel();
    super.dispose();
  }

  /// Create a backup if one is due. Returns whether a backup was created.
  Future<bool> runIfDue() async {
    final destination = _settings.backupPath;
    if (!_settings.autoBackupEnabled || destination == null || _isRunning) {
      return false;
    }

    _isRunning = true;
    try {
      final previous = _backupsIn(destination);
      _lastBackup = previous.firstOrNull?.time;
      if (!_isDue(_lastBackup) || !await _changedSince(_lastBackup)) {
        _error = null;
        return false;
      }

      notifyListeners();
      final file = await _createBackup(destination);
      if (file == null) throw const FileSystemException('No backup created');

      _error = null;
      final backups = _backupsIn(destination);
      _lastBackup = backups.firstOrNull?.time;
      for (final old in backups.skip(_settings.autoBackupKeepCount)) {
        await old.file.delete();
        logInfo('Removed old automatic backup: ${old.file.path}',
            tag: 'AutoBackup');
      }
      return true;
    } catch (e, stackTrace) {
      _error = e.toString();
      logError('Automatic backup failed',
          error: e, stackTrace: stackTrace, tag: 'AutoBackup');
      return false;
    } finally {
      _isRunning = false;
      notifyListeners();
    }
  }

  /// Counts calendar days, so a daily backup does not slip when the app is
  /// opened a little earlier than the day before.
  bool _isDue(DateTime? last) {
    if (last == null) return true;
    final now = _now();
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(last.year, last.month, last.day))
        .inDays;
    // A negative value means the clock was wrong before; back up again.
    return days < 0 || days >= _settings.autoBackupIntervalDays;
  }

  Future<bool> _changedSince(DateTime? last) async {
    if (last == null) return true;
    final root = await _userDataPath();
    await for (final entity in Directory(root).list(recursive: true)) {
      if (BackupService.isInternalPath(p.relative(entity.path, from: root))) {
        continue;
      }
      // Folder timestamps change when something inside is added or deleted.
      if ((await entity.stat()).modified.isAfter(last)) return true;
    }
    return false;
  }

  /// Automatic backups in [destination], newest first.
  static List<({File file, DateTime time})> _backupsIn(String destination) {
    final dir = Directory(destination);
    if (!dir.existsSync()) return [];
    final backups = <({File file, DateTime time})>[];
    for (final file in dir.listSync().whereType<File>()) {
      final match = _fileName.firstMatch(p.basename(file.path));
      if (match == null) continue;
      final time = DateTime.tryParse(
          '${match[1]}T${match[2]}:${match[3]}:${match[4]}');
      if (time != null) backups.add((file: file, time: time));
    }
    return backups..sort((a, b) => b.time.compareTo(a.time));
  }
}
