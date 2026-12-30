import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../constants/app_constants.dart';
import '../models/update_info.dart';
import '../utils/archive_utils.dart';
import '../utils/version_utils.dart';
import '../utils/platform_utils.dart';
import 'log_service.dart';
import 'safe_file.dart';

/// Service for checking and installing application updates from GitHub releases
class UpdateService extends ChangeNotifier {
  UpdateState _state = UpdateState.idle;
  UpdateInfo? _updateInfo;
  String? _errorMessage;
  double _downloadProgress = 0.0;
  DateTime? _lastCheckTime;
  String? _downloadedZipPath;
  String? _extractedUpdatePath;

  // Cancellation token for download
  bool _downloadCancelled = false;

  UpdateState get state => _state;
  UpdateInfo? get updateInfo => _updateInfo;
  String? get errorMessage => _errorMessage;
  double get downloadProgress => _downloadProgress;
  DateTime? get lastCheckTime => _lastCheckTime;
  bool get hasUpdate => _state == UpdateState.available;

  /// Current app version from constants
  String get currentVersion => AppInfo.version;

  /// Check for updates from GitHub releases
  Future<void> checkForUpdates({bool force = false}) async {
    // Respect rate limits unless forced
    if (!force && _lastCheckTime != null) {
      final elapsed = DateTime.now().difference(_lastCheckTime!);
      if (elapsed < UpdateConfig.minCheckInterval) {
        logDebug(
            'Skipping update check - last check was ${elapsed.inMinutes} minutes ago',
            tag: 'Update');
        return;
      }
    }

    if (_state.isLoading) return;

    _setState(UpdateState.checking);
    _errorMessage = null;

    try {
      final client = http.Client();
      try {
        final response = await client.get(
          Uri.parse(UpdateConfig.releasesApiUrl),
          headers: {
            'Accept': 'application/vnd.github.v3+json',
            'User-Agent': 'MyJob-App/${AppInfo.version}',
          },
        ).timeout(UpdateConfig.checkTimeout);

        _lastCheckTime = DateTime.now();

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          _updateInfo = UpdateInfo.fromGitHubRelease(json);

          // Compare versions
          final current = SemanticVersion.parse(currentVersion);
          final latest = SemanticVersion.parse(_updateInfo!.version);

          if (latest.isNewerThan(current)) {
            _setState(UpdateState.available);
            logInfo(
                'Update available: $currentVersion -> ${_updateInfo!.version}'
                '${_updateInfo!.hasValidDownload ? '' : ' (no direct download)'}',
                tag: 'Update');
          } else {
            _setState(UpdateState.upToDate);
            logInfo('Already on latest version: $currentVersion',
                tag: 'Update');
          }
        } else if (response.statusCode == 404) {
          // No published releases found on GitHub
          _setError('No releases found. Check manually at github.com');
          logWarning('No releases found on GitHub (404)', tag: 'Update');
        } else if (response.statusCode == 403) {
          // Rate limited
          _setError('GitHub API rate limit exceeded. Try again later.');
        } else {
          _setError('Failed to check for updates (${response.statusCode})');
        }
      } finally {
        client.close();
      }
    } on SocketException {
      _setError('No internet connection. Please check your network.');
    } on HttpException catch (e) {
      _setError('Network error: ${e.message}');
    } on FormatException {
      _setError('Invalid response from server.');
    } catch (e) {
      _setError('Failed to check for updates: $e');
    }
  }

  /// Download the update ZIP file
  Future<void> downloadUpdate() async {
    if (_updateInfo == null || !_state.canDownload) return;

    // No direct download URL — fall back to the releases page
    if (!_updateInfo!.hasValidDownload) {
      logInfo('No direct download URL, opening releases page', tag: 'Update');
      await openReleasesPage();
      return;
    }

    _setState(UpdateState.downloading);
    _downloadProgress = 0.0;
    _downloadCancelled = false;
    _errorMessage = null;

    try {
      final tempDir = Directory.systemTemp;
      final zipFilename = 'MyJob-v${_updateInfo!.version}-windows.zip';
      final zipPath = p.join(tempDir.path, zipFilename);

      logInfo('Downloading update to: $zipPath', tag: 'Update');

      // Download with progress tracking
      final client = http.Client();
      try {
        final request =
            http.Request('GET', Uri.parse(_updateInfo!.downloadUrl));
        request.headers['User-Agent'] = 'MyJob-App/${AppInfo.version}';

        final response = await client.send(request);

        if (response.statusCode != 200) {
          _setError('Download failed (${response.statusCode})');
          return;
        }

        final contentLength =
            response.contentLength ?? _updateInfo!.downloadSize;
        final buffer = BytesBuilder(copy: false);
        int received = 0;

        await for (final chunk in response.stream) {
          if (_downloadCancelled) {
            logInfo('Download cancelled by user', tag: 'Update');
            _setState(UpdateState.available);
            return;
          }

          buffer.add(chunk);
          received += chunk.length;

          if (contentLength > 0) {
            _downloadProgress = received / contentLength;
            notifyListeners();
          }
        }

        final bytes = buffer.takeBytes();

        // Write to file
        final zipFile = File(zipPath);
        await zipFile.writeAsBytes(bytes);
        _downloadedZipPath = zipPath;

        logInfo('Download complete: ${bytes.length} bytes', tag: 'Update');

        // Verify integrity before extraction
        if (!await _verifyChecksum(bytes)) return;

        // Extract the update
        await _extractUpdate();
      } finally {
        client.close();
      }
    } on SocketException {
      _setError('Download interrupted. Please check your connection.');
    } catch (e) {
      _setError('Download failed: $e');
    }
  }

  /// Cancel an ongoing download
  void cancelDownload() {
    _downloadCancelled = true;
  }

  /// Verify the downloaded ZIP against the published SHA256 checksum.
  /// Returns true if verification passes or the release has no checksum. A
  /// published checksum that cannot be fetched counts as a failure.
  Future<bool> _verifyChecksum(List<int> bytes) async {
    if (_updateInfo?.checksumUrl == null) {
      logDebug('No checksum URL available — skipping verification',
          tag: 'Update');
      return true;
    }

    _setState(UpdateState.verifying);

    try {
      final client = http.Client();
      try {
        final response = await client.get(
          Uri.parse(_updateInfo!.checksumUrl!),
          headers: {'User-Agent': 'MyJob-App/${AppInfo.version}'},
        ).timeout(UpdateConfig.checkTimeout);

        if (response.statusCode != 200) {
          _setError('Could not verify the download: its checksum is '
              'unavailable (${response.statusCode}). Please try again.');
          return false;
        }

        // .sha256 files typically contain: "<hash>  <filename>" or just "<hash>"
        final expectedHash =
            response.body.trim().split(RegExp(r'\s+')).first.toLowerCase();
        final actualHash = sha256.convert(bytes).toString().toLowerCase();

        if (expectedHash == actualHash) {
          logInfo('Checksum verified: $actualHash', tag: 'Update');
          return true;
        } else {
          logError(
              'Checksum mismatch! Expected: $expectedHash, Got: $actualHash',
              tag: 'Update');
          _setError(
              'Download integrity check failed. The file may be corrupted. '
              'Please try again.');
          return false;
        }
      } finally {
        client.close();
      }
    } catch (e) {
      _setError('Could not verify the download. Please try again. ($e)');
      return false;
    }
  }

  /// Extract the downloaded ZIP to a temp folder
  Future<void> _extractUpdate() async {
    if (_downloadedZipPath == null) return;

    _setState(UpdateState.extracting);

    try {
      final tempDir = Directory.systemTemp;
      final extractPath = p.join(tempDir.path, 'MyJob_Update');
      final extractDir = Directory(extractPath);

      // Clean up any previous extraction
      if (extractDir.existsSync()) {
        extractDir.deleteSync(recursive: true);
      }
      extractDir.createSync(recursive: true);

      logInfo('Extracting update to: $extractPath', tag: 'Update');

      // Extract in isolate to keep UI responsive
      final success = await compute(_extractZipIsolate, {
        'zipPath': _downloadedZipPath!,
        'destPath': extractPath,
      });

      if (success) {
        _extractedUpdatePath = extractPath;
        _setState(UpdateState.readyToInstall);
        logInfo('Extraction complete', tag: 'Update');
      } else {
        _setError('Failed to extract update. The download may be corrupted.');
      }
    } catch (e) {
      _setError('Extraction failed: $e');
    }
  }

  /// Install the update by generating and running a PowerShell updater script.
  Future<void> installUpdate() async {
    if (_extractedUpdatePath == null || !_state.canInstall) return;

    _setState(UpdateState.installing);

    try {
      final appDir = p.dirname(Platform.resolvedExecutable);
      final scriptPath = await _generateUpdaterScript(appDir);

      logInfo('Launching updater script: $scriptPath', tag: 'Update');

      // -EncodedCommand (UTF-16LE Base64) is not subject to the execution
      // policy. It only loads the script file, because cmd.exe limits the
      // length of a command line.
      final bootstrap = 'Invoke-Expression (Get-Content -Raw -Encoding UTF8 '
          '-LiteralPath ${_psQuote(scriptPath)})';
      final encodedCommand = base64.encode([
        for (final unit in bootstrap.codeUnits) ...[unit & 0xFF, unit >> 8],
      ]);

      // Edits made just before must reach the disk before the app exits
      await SafeFile.flush();

      // Route through cmd /c start /b to break Job Object inheritance.
      // ProcessStartMode.detached alone uses DETACHED_PROCESS, which does NOT
      // escape the parent's Windows Job Object. If the Job carries
      // JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE (set by VS Code, Explorer, etc.),
      // the child is killed the instant exit(0) closes the parent.
      // cmd's "start" spawns an independent process that survives the parent's exit.
      await Process.start(
        'cmd.exe',
        [
          '/c',
          'start',
          '/b',
          'powershell.exe',
          '-NonInteractive',
          '-EncodedCommand',
          encodedCommand
        ],
        mode: ProcessStartMode.detached,
      );

      logInfo('Exiting app for update...', tag: 'Update');
      exit(0);
    } catch (e) {
      _setError('Failed to start update installer: $e');
    }
  }

  /// Write the updater script and return its path.
  Future<String> _generateUpdaterScript(String appDir) async {
    final temp = Directory.systemTemp.path;
    final exeName = p.basename(Platform.resolvedExecutable);

    // Unwrap single-folder ZIP root (e.g. MyJob-v1.2.0-windows/)
    var contentPath = _extractedUpdatePath!;
    final subdirs =
        Directory(contentPath).listSync().whereType<Directory>().toList();
    if (subdirs.length == 1) contentPath = subdirs.first.path;
    if (!File(p.join(contentPath, exeName)).existsSync()) {
      throw StateError('The update does not contain $exeName');
    }

    final scriptPath = p.join(temp, 'myjob_updater.ps1');
    await File(scriptPath).writeAsString(buildUpdaterScript(
      version: _updateInfo?.version ?? '',
      contentPath: contentPath,
      appDir: appDir,
      exeName: exeName,
      backupPath: p.join(temp, 'MyJob_Previous'),
      logPath: p.join(temp, 'myjob_update.log'),
      cleanUp: [
        _extractedUpdatePath!,
        if (_downloadedZipPath != null) _downloadedZipPath!
      ],
    ));
    logDebug('Updater script generated at: $scriptPath', tag: 'Update');
    return scriptPath;
  }

  /// The PowerShell script that performs the actual update.
  ///
  /// It waits for the app in [appDir] to exit, keeps a copy of the installed
  /// version in [backupPath], copies the new files and restarts the app. If
  /// copying fails, the previous version is put back. UserData is never
  /// touched. Every step is logged to [logPath].
  @visibleForTesting
  static String buildUpdaterScript({
    required String version,
    required String contentPath,
    required String appDir,
    required String exeName,
    required String backupPath,
    required String logPath,
    List<String> cleanUp = const [],
  }) {
    // Single-quoted PowerShell strings are literal, only quotes need doubling
    final processName =
        exeName.replaceAll(RegExp(r'\.exe$', caseSensitive: false), '');

    return '''
\$log = ${_psQuote(logPath)}
\$new = ${_psQuote(contentPath)}
\$app = ${_psQuote(appDir)}
\$old = ${_psQuote(backupPath)}
\$exe = ${_psQuote(p.join(appDir, exeName))}

function Log(\$msg) {
    "[\$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))] \$msg" |
        Out-File -Append -Encoding utf8 -FilePath \$log
}
# Robocopy exit codes 0-7 are success, 8 and above are errors
function Copy-App(\$from, \$to) {
    & robocopy \$from \$to /E /XD UserData /R:3 /W:1 /NP /NFL /NDL 2>&1 |
        Out-File -Append -Encoding utf8 -FilePath \$log
    return (\$LASTEXITCODE -lt 8)
}
function Start-App { Start-Process -FilePath \$exe -WorkingDirectory \$app }
# Only this installation counts, other copies may keep running
function Test-Running {
    [bool](Get-Process -Name ${_psQuote(processName)} -ErrorAction SilentlyContinue |
        Where-Object { \$_.Path -eq \$exe })
}

Log ('=== Update to ' + ${_psQuote(version)} + ' started ===')
\$waited = 0
while (Test-Running) {
    if (\$waited -ge 60) {
        Log 'ERROR: The app is still running, nothing was changed'
        exit 1
    }
    Start-Sleep -Seconds 1
    \$waited++
}

if (Test-Path -LiteralPath \$old) {
    Remove-Item -LiteralPath \$old -Recurse -Force -ErrorAction SilentlyContinue
}
if (-not (Copy-App \$app \$old)) {
    Log 'ERROR: Could not save the installed version, nothing was changed'
    Start-App
    exit 1
}

if (-not (Copy-App \$new \$app)) {
    Log 'ERROR: Copying failed, putting the previous version back'
    if (Copy-App \$old \$app) { Log 'Previous version restored' }
    else { Log "ERROR: Restore incomplete, the previous version is in \$old" }
    Start-App
    exit 1
}

Log 'Files copied, cleaning up'
foreach (\$path in @(${[backupPath, ...cleanUp].map(_psQuote).join(', ')})) {
    Remove-Item -LiteralPath \$path -Recurse -Force -ErrorAction SilentlyContinue
}
Start-App
Log '=== Update complete ==='
''';
  }

  /// Literal PowerShell string. Doubles quotes, including the typographic ones
  /// PowerShell also accepts.
  static String _psQuote(String value) =>
      "'${value.replaceAllMapped(RegExp("['\u2018\u2019\u201A\u201B]"), (m) => '${m[0]}${m[0]}')}'";

  /// Open the GitHub releases page in browser (fallback for manual update)
  Future<void> openReleasesPage() async {
    await PlatformUtils.openUrl(UpdateConfig.releasesPageUrl);
  }

  /// Reset state (e.g., after dismissing an error)
  void reset() {
    _state = UpdateState.idle;
    _errorMessage = null;
    _downloadProgress = 0.0;
    notifyListeners();
  }

  void _setState(UpdateState newState) {
    _state = newState;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _state = UpdateState.error;
    notifyListeners();
    logError('Update error: $message', tag: 'Update');
  }

  /// Isolate function for ZIP extraction
  static Future<bool> _extractZipIsolate(Map<String, String> params) async {
    try {
      final zipPath = params['zipPath']!;
      final destPath = params['destPath']!;

      final bytes = File(zipPath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);

      debugPrint('[Update Isolate] Extracting ${archive.length} files...');

      for (final file in archive) {
        final filename = file.name;

        final resolvedPath = safeExtractionPath(destPath, filename);
        if (resolvedPath == null) {
          debugPrint('[Update Isolate] Rejected entry: $filename');
          return false;
        }

        if (file.isFile) {
          final data = file.content as List<int>;
          final outFile = File(resolvedPath);
          outFile.parent.createSync(recursive: true);
          outFile.writeAsBytesSync(data);
        } else {
          final outDir = Directory(resolvedPath);
          outDir.createSync(recursive: true);
        }
      }

      debugPrint('[Update Isolate] Extraction complete');
      return true;
    } catch (e) {
      debugPrint('[Update Isolate] Error: $e');
      return false;
    }
  }
}
