import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'log_service.dart';
import 'safe_file.dart';
import 'package:path/path.dart' as p;
import '../models/cv_template.dart';
import '../models/cover_letter_template.dart';
import '../constants/json_constants.dart';
import '../constants/app_constants.dart';

/// Storage service for CV and Cover Letter templates and instances
class TemplatesStorageService {
  TemplatesStorageService._();
  static final TemplatesStorageService instance = TemplatesStorageService._();

  String? _userDataPath;

  /// Get the portable UserData folder path
  Future<String> getUserDataPath() async {
    if (_userDataPath != null) return _userDataPath!;

    final exePath = Platform.resolvedExecutable;
    final exeDir = p.dirname(exePath);
    _userDataPath = p.join(exeDir, 'UserData');

    final userDataDir = Directory(_userDataPath!);
    if (!userDataDir.existsSync()) {
      userDataDir.createSync(recursive: true);
    }

    // Create subdirectories
    for (final subDir in [
      'cv_templates',
      'cover_letter_templates',
      'cv_instances',
      'cover_letter_instances',
      'profile_pictures', // Profile pictures stored here
    ]) {
      final dir = Directory(p.join(_userDataPath!, subDir));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
    }

    return _userDataPath!;
  }

  // ============================================================================
  // PROFILE PICTURE STORAGE
  // ============================================================================

  /// Save profile picture to language-specific profile folder
  ///
  /// Copies the image file to UserData/profiles/{language}/ and returns the new path.
  /// The filename is 'profile_picture.[extension]' (overwrites existing).
  Future<String?> saveProfilePicture(String sourcePath,
      {DocumentLanguage? language}) async {
    try {
      logInfo('Saving profile picture', tag: 'TemplatesStorage');
      logDebug('Source path: "$sourcePath"', tag: 'TemplatesStorage');
      logDebug(
          'Language: ${language?.code ?? "not specified"}', tag: 'TemplatesStorage');

      final sourceFile = File(sourcePath);
      if (!sourceFile.existsSync()) {
        logWarning('Source file not found: $sourcePath', tag: 'TemplatesStorage');
        return null;
      }

      final userDataPath = await getUserDataPath();
      final extension = p.extension(sourcePath).toLowerCase();

      // If language is specified, save to profiles/{language}/
      // Otherwise save to generic profile_pictures/ for backward compatibility
      String destPath;
      if (language != null) {
        final profileDir = p.join(userDataPath, 'profiles', language.code);
        final dir = Directory(profileDir);
        if (!dir.existsSync()) {
          dir.createSync(recursive: true);
        }
        destPath = p.join(profileDir, 'profile_picture$extension');
        logDebug('Saving to profile folder: $destPath', tag: 'TemplatesStorage');
      } else {
        final filename =
            'profile_${DateTime.now().millisecondsSinceEpoch}$extension';
        destPath = p.join(userDataPath, 'profile_pictures', filename);
        logDebug('Saving to generic folder: $destPath', tag: 'TemplatesStorage');
      }

      await sourceFile.copy(destPath);
      logInfo('Profile picture saved: $destPath', tag: 'TemplatesStorage');
      return destPath;
    } catch (e) {
      logError('Error saving profile picture', error: e, tag: 'TemplatesStorage');
      return null;
    }
  }

  /// Load profile picture bytes from UserData
  Future<Uint8List?> loadProfilePictureBytes(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return null;
    try {
      final file = File(imagePath);
      if (file.existsSync()) {
        return await file.readAsBytes();
      }
    } catch (e) {
      logError('Error loading profile picture', error: e, tag: 'TemplatesStorage');
    }
    return null;
  }

  /// Delete profile picture from UserData
  Future<void> deleteProfilePicture(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return;
    try {
      final file = File(imagePath);
      if (file.existsSync()) {
        await file.delete();
        logInfo('Profile picture deleted: $imagePath', tag: 'TemplatesStorage');
      }
    } catch (e) {
      logError('Error deleting profile picture', error: e, tag: 'TemplatesStorage');
    }
  }

  /// Check if a path is in the UserData profile_pictures folder
  Future<bool> isStoredProfilePicture(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return false;
    final userDataPath = await getUserDataPath();
    final profilePicturesDir = p.join(userDataPath, 'profile_pictures');
    return imagePath.startsWith(profilePicturesDir);
  }

  /// Get the default profile picture path (if any exists)
  Future<String?> getDefaultProfilePicturePath() async {
    try {
      final userDataPath = await getUserDataPath();
      final dir = Directory(p.join(userDataPath, 'profile_pictures'));

      if (!dir.existsSync()) return null;

      final files = dir.listSync().whereType<File>().toList();
      if (files.isEmpty) return null;

      // Return the most recently modified profile picture
      files.sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      return files.first.path;
    } catch (e) {
      logError('Error getting default profile picture', error: e, tag: 'TemplatesStorage');
      return null;
    }
  }

  // ============================================================================
  // CV TEMPLATES
  // ============================================================================

  Future<List<CvTemplate>> loadCvTemplates() async {
    try {
      final userDataPath = await getUserDataPath();
      final dir = Directory(p.join(userDataPath, 'cv_templates'));
      final templates = <CvTemplate>[];

      if (!dir.existsSync()) return templates;

      for (final file in dir.listSync().whereType<File>()) {
        if (file.path.endsWith('.json')) {
          try {
            final content = await file.readAsString();
            final json = jsonDecode(content) as Map<String, dynamic>;
            templates.add(CvTemplate.fromJson(json));
          } catch (e) {
            logError('Error loading CV template ${file.path}', error: e, tag: 'TemplatesStorage');
          }
        }
      }

      templates.sort((a, b) {
        final aDate = a.lastModified ?? a.createdAt ?? DateTime(1970);
        final bDate = b.lastModified ?? b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });

      return templates;
    } catch (e) {
      logError('Error loading CV templates', error: e, tag: 'TemplatesStorage');
      return [];
    }
  }

  Future<void> saveCvTemplate(CvTemplate template) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cv_templates', '${template.id}.json'));

      final updatedTemplate = template.copyWith(lastModified: DateTime.now());
      await SafeFile.writeString(
        file,
        JsonConstants.prettyEncoder.convert(updatedTemplate.toJson()),
      );

      logInfo('CV template saved: ${template.id}', tag: 'TemplatesStorage');
    } catch (e) {
      logError('Error saving CV template', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<void> deleteCvTemplate(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(userDataPath, 'cv_templates', '$id.json'));

      if (file.existsSync()) {
        await file.delete();
        logInfo('CV template deleted: $id', tag: 'TemplatesStorage');
      }
    } catch (e) {
      logError('Error deleting CV template', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<CvTemplate?> loadCvTemplate(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(userDataPath, 'cv_templates', '$id.json'));

      if (!file.existsSync()) return null;

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      return CvTemplate.fromJson(json);
    } catch (e) {
      logError('Error loading CV template $id', error: e, tag: 'TemplatesStorage');
      return null;
    }
  }

  // ============================================================================
  // COVER LETTER TEMPLATES
  // ============================================================================

  Future<List<CoverLetterTemplate>> loadCoverLetterTemplates() async {
    try {
      final userDataPath = await getUserDataPath();
      final dir = Directory(p.join(userDataPath, 'cover_letter_templates'));
      final templates = <CoverLetterTemplate>[];

      if (!dir.existsSync()) return templates;

      for (final file in dir.listSync().whereType<File>()) {
        if (file.path.endsWith('.json')) {
          try {
            final content = await file.readAsString();
            final json = jsonDecode(content) as Map<String, dynamic>;
            templates.add(CoverLetterTemplate.fromJson(json));
          } catch (e) {
            logError('Error loading cover letter template ${file.path}', error: e, tag: 'TemplatesStorage');
          }
        }
      }

      templates.sort((a, b) {
        final aDate = a.lastModified ?? a.createdAt ?? DateTime(1970);
        final bDate = b.lastModified ?? b.createdAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });

      return templates;
    } catch (e) {
      logError('Error loading cover letter templates', error: e, tag: 'TemplatesStorage');
      return [];
    }
  }

  Future<void> saveCoverLetterTemplate(CoverLetterTemplate template) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(
          userDataPath, 'cover_letter_templates', '${template.id}.json'));

      final updatedTemplate = template.copyWith(lastModified: DateTime.now());
      await SafeFile.writeString(
        file,
        JsonConstants.prettyEncoder.convert(updatedTemplate.toJson()),
      );

      logInfo('Cover letter template saved: ${template.id}', tag: 'TemplatesStorage');
    } catch (e) {
      logError('Error saving cover letter template', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<void> deleteCoverLetterTemplate(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cover_letter_templates', '$id.json'));

      if (file.existsSync()) {
        await file.delete();
        logInfo('Cover letter template deleted: $id', tag: 'TemplatesStorage');
      }
    } catch (e) {
      logError('Error deleting cover letter template', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<CoverLetterTemplate?> loadCoverLetterTemplate(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cover_letter_templates', '$id.json'));

      if (!file.existsSync()) return null;

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      return CoverLetterTemplate.fromJson(json);
    } catch (e) {
      logError('Error loading cover letter template $id', error: e, tag: 'TemplatesStorage');
      return null;
    }
  }

  // ============================================================================
  // CV INSTANCES
  // ============================================================================

  Future<List<CvInstance>> loadCvInstances() async {
    try {
      final userDataPath = await getUserDataPath();
      final dir = Directory(p.join(userDataPath, 'cv_instances'));
      final instances = <CvInstance>[];

      if (!dir.existsSync()) return instances;

      for (final file in dir.listSync().whereType<File>()) {
        if (file.path.endsWith('.json')) {
          try {
            final content = await file.readAsString();
            final json = jsonDecode(content) as Map<String, dynamic>;
            instances.add(CvInstance.fromJson(json));
          } catch (e) {
            logError('Error loading CV instance ${file.path}', error: e, tag: 'TemplatesStorage');
          }
        }
      }

      return instances;
    } catch (e) {
      logError('Error loading CV instances', error: e, tag: 'TemplatesStorage');
      return [];
    }
  }

  Future<void> saveCvInstance(CvInstance instance) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cv_instances', '${instance.id}.json'));

      final updatedInstance = instance.copyWith(lastModified: DateTime.now());
      await SafeFile.writeString(
        file,
        JsonConstants.prettyEncoder.convert(updatedInstance.toJson()),
      );

      logInfo('CV instance saved: ${instance.id}', tag: 'TemplatesStorage');
    } catch (e) {
      logError('Error saving CV instance', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<void> deleteCvInstance(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(userDataPath, 'cv_instances', '$id.json'));

      if (file.existsSync()) {
        await file.delete();
        logInfo('CV instance deleted: $id', tag: 'TemplatesStorage');
      }
    } catch (e) {
      logError('Error deleting CV instance', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<CvInstance?> loadCvInstance(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(userDataPath, 'cv_instances', '$id.json'));

      if (!file.existsSync()) return null;

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      return CvInstance.fromJson(json);
    } catch (e) {
      logError('Error loading CV instance $id', error: e, tag: 'TemplatesStorage');
      return null;
    }
  }

  // ============================================================================
  // COVER LETTER INSTANCES
  // ============================================================================

  Future<List<CoverLetterInstance>> loadCoverLetterInstances() async {
    try {
      final userDataPath = await getUserDataPath();
      final dir = Directory(p.join(userDataPath, 'cover_letter_instances'));
      final instances = <CoverLetterInstance>[];

      if (!dir.existsSync()) return instances;

      for (final file in dir.listSync().whereType<File>()) {
        if (file.path.endsWith('.json')) {
          try {
            final content = await file.readAsString();
            final json = jsonDecode(content) as Map<String, dynamic>;
            instances.add(CoverLetterInstance.fromJson(json));
          } catch (e) {
            logError('Error loading cover letter instance ${file.path}', error: e, tag: 'TemplatesStorage');
          }
        }
      }

      return instances;
    } catch (e) {
      logError('Error loading cover letter instances', error: e, tag: 'TemplatesStorage');
      return [];
    }
  }

  Future<void> saveCoverLetterInstance(CoverLetterInstance instance) async {
    try {
      final userDataPath = await getUserDataPath();
      final file = File(p.join(
          userDataPath, 'cover_letter_instances', '${instance.id}.json'));

      final updatedInstance = instance.copyWith(lastModified: DateTime.now());
      await SafeFile.writeString(
        file,
        JsonConstants.prettyEncoder.convert(updatedInstance.toJson()),
      );

      logInfo('Cover letter instance saved: ${instance.id}', tag: 'TemplatesStorage');
    } catch (e) {
      logError('Error saving cover letter instance', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<void> deleteCoverLetterInstance(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cover_letter_instances', '$id.json'));

      if (file.existsSync()) {
        await file.delete();
        logInfo('Cover letter instance deleted: $id', tag: 'TemplatesStorage');
      }
    } catch (e) {
      logError('Error deleting cover letter instance', error: e, tag: 'TemplatesStorage');
      rethrow;
    }
  }

  Future<CoverLetterInstance?> loadCoverLetterInstance(String id) async {
    try {
      final userDataPath = await getUserDataPath();
      final file =
          File(p.join(userDataPath, 'cover_letter_instances', '$id.json'));

      if (!file.existsSync()) return null;

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      return CoverLetterInstance.fromJson(json);
    } catch (e) {
      logError('Error loading cover letter instance $id', error: e, tag: 'Templates');
      return null;
    }
  }

  // ============================================================================
  // BULK OPERATIONS
  // ============================================================================

  /// Get instances for a specific application
  Future<List<CvInstance>> getCvInstancesForApplication(
      String applicationId) async {
    final allInstances = await loadCvInstances();
    return allInstances.where((i) => i.applicationId == applicationId).toList();
  }

  Future<List<CoverLetterInstance>> getCoverLetterInstancesForApplication(
      String applicationId) async {
    final allInstances = await loadCoverLetterInstances();
    return allInstances.where((i) => i.applicationId == applicationId).toList();
  }

  /// Delete all instances for an application (when deleting application)
  Future<void> deleteInstancesForApplication(String applicationId) async {
    final cvInstances = await getCvInstancesForApplication(applicationId);
    final clInstances =
        await getCoverLetterInstancesForApplication(applicationId);

    for (final instance in cvInstances) {
      await deleteCvInstance(instance.id);
    }

    for (final instance in clInstances) {
      await deleteCoverLetterInstance(instance.id);
    }
  }
}
