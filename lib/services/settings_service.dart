import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../models/template_style.dart';
import '../constants/json_constants.dart';
import 'storage_service.dart';
import 'log_service.dart';
import 'safe_file.dart';

/// Portable settings service that stores configuration in a JSON file
class SettingsService extends ChangeNotifier {
  static const Color defaultAccentColor = Color(0xFF10B981); // Green

  ThemeMode _themeMode = ThemeMode.dark;
  Color _accentColor = defaultAccentColor;
  TemplateStyle _defaultCvTemplate = TemplateStyle.electric;
  TemplateStyle _defaultCoverLetterTemplate = TemplateStyle.electric;
  String? _backupPath;
  String _appLanguage = 'en';
  bool _autoBackupEnabled = false;
  int _autoBackupIntervalDays = 1;
  int _autoBackupKeepCount = 10;

  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String? get backupPath => _backupPath;
  String get appLanguage => _appLanguage;
  bool get autoBackupEnabled => _autoBackupEnabled;
  int get autoBackupIntervalDays => _autoBackupIntervalDays;
  int get autoBackupKeepCount => _autoBackupKeepCount;
  TemplateStyle get defaultCvTemplate => _defaultCvTemplate;
  TemplateStyle get defaultCoverLetterTemplate => _defaultCoverLetterTemplate;

  Future<String> _getUserDataPath() async {
    // Use StorageService for consistent path resolution across all services
    return StorageService.instance.getUserDataPath();
  }

  Future<File> _getSettingsFile() async {
    final userDataPath = await _getUserDataPath();
    return File(p.join(userDataPath, 'settings.json'));
  }

  Future<void> loadSettings() async {
    try {
      final file = await _getSettingsFile();

      if (!file.existsSync()) {
        logDebug('No settings file found, using defaults', tag: 'Settings');
        return;
      }

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;

      final themeModeStr = json['themeMode'] as String?;
      if (themeModeStr != null) {
        _themeMode = ThemeMode.values.firstWhere(
          (e) => e.toString() == themeModeStr,
          orElse: () => ThemeMode.system,
        );
      }

      final accentColorInt = json['accentColor'] as int?;
      if (accentColorInt != null) {
        _accentColor = Color(accentColorInt);
      }

      if (json['defaultCvTemplate'] != null) {
        _defaultCvTemplate = TemplateStyle.fromJson(
          json['defaultCvTemplate'] as Map<String, dynamic>,
        );
      }

      if (json['defaultCoverLetterTemplate'] != null) {
        _defaultCoverLetterTemplate = TemplateStyle.fromJson(
          json['defaultCoverLetterTemplate'] as Map<String, dynamic>,
        );
      }

      _backupPath = json['backupPath'] as String?;
      _appLanguage = json['appLanguage'] as String? ?? 'en';
      _autoBackupEnabled = json['autoBackupEnabled'] == true;
      final interval = json['autoBackupIntervalDays'];
      if (interval is int && interval > 0) _autoBackupIntervalDays = interval;
      final keep = json['autoBackupKeepCount'];
      if (keep is int && keep > 0) _autoBackupKeepCount = keep;

      logInfo('Settings loaded successfully', tag: 'Settings');
      notifyListeners();
    } catch (e) {
      SafeFile.markUnreadable(await _getSettingsFile());
      logError('Error loading settings', error: e, tag: 'Settings');
    }
  }

  Future<void> _saveSettings() async {
    try {
      final file = await _getSettingsFile();

      final json = {
        'themeMode': _themeMode.toString(),
        'accentColor': _accentColor.toARGB32(),
        'defaultCvTemplate': _defaultCvTemplate.toJson(),
        'defaultCoverLetterTemplate': _defaultCoverLetterTemplate.toJson(),
        'backupPath': _backupPath,
        'appLanguage': _appLanguage,
        'autoBackupEnabled': _autoBackupEnabled,
        'autoBackupIntervalDays': _autoBackupIntervalDays,
        'autoBackupKeepCount': _autoBackupKeepCount,
      };

      await SafeFile.writeString(
        file,
        JsonConstants.prettyEncoder.convert(json),
      );

      logDebug('Settings saved', tag: 'Settings');
    } catch (e) {
      logError('Error saving settings', error: e, tag: 'Settings');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  Future<void> setDefaultCvTemplate(TemplateStyle template) async {
    _defaultCvTemplate = template;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setDefaultCoverLetterTemplate(TemplateStyle template) async {
    _defaultCoverLetterTemplate = template;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setAppLanguage(String languageCode) async {
    _appLanguage = languageCode;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setBackupPath(String? path) async {
    _backupPath = path;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setAutoBackup({
    bool? enabled,
    int? intervalDays,
    int? keepCount,
  }) async {
    _autoBackupEnabled = enabled ?? _autoBackupEnabled;
    _autoBackupIntervalDays = intervalDays ?? _autoBackupIntervalDays;
    _autoBackupKeepCount = keepCount ?? _autoBackupKeepCount;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> resetSettings() async {
    _themeMode = ThemeMode.dark;
    _accentColor = defaultAccentColor;
    _defaultCvTemplate = TemplateStyle.electric;
    _defaultCoverLetterTemplate = TemplateStyle.electric;
    _backupPath = null;
    _appLanguage = 'en';
    _autoBackupEnabled = false;
    _autoBackupIntervalDays = 1;
    _autoBackupKeepCount = 10;

    notifyListeners();
    await _saveSettings();

    logInfo('Settings reset to defaults', tag: 'Settings');
  }
}
