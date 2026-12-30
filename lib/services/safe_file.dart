import 'dart:io';
import 'package:path/path.dart' as p;
import 'log_service.dart';

/// Crash-safe text file writes for everything stored in UserData.
///
/// - Writes to the same file run one after another, so overlapping auto-saves
///   cannot mix their contents.
/// - Content goes to a temporary file first and then replaces the target, so
///   an interrupted write leaves the previous version intact.
/// - A file that could not be read (see [markUnreadable]) is copied aside
///   before it is overwritten, so its data can still be recovered.
class SafeFile {
  SafeFile._();

  static final Map<String, _Write> _pending = {};
  static final Set<String> _unreadable = {};

  static String _key(File file) => p.canonicalize(file.absolute.path);

  /// Remember that loading [file] failed. The next [writeString] keeps a copy
  /// of the original next to it.
  static void markUnreadable(File file) => _unreadable.add(_key(file));

  /// Replace the content of [file] with [contents]. The parent folder must
  /// exist.
  ///
  /// While a write to the same file is still waiting for its turn, a newer one
  /// takes its place instead of queueing up (fast typing saves per keystroke).
  static Future<void> writeString(File file, String contents) {
    final key = _key(file);
    final last = _pending[key];
    if (last != null && !last.started) {
      last.contents = contents;
      return last.done;
    }

    final write = _Write(contents);
    _pending[key] = write;
    write.done = _run(file, key, write, last);
    return write.done;
  }

  /// Wait until all writes requested so far are finished.
  static Future<void> flush() async {
    for (final write in _pending.values.toList()) {
      try {
        await write.done;
      } catch (_) {
        // Already reported to whoever requested the write.
      }
    }
  }

  static Future<void> _run(
      File file, String key, _Write write, _Write? previous) async {
    try {
      await previous?.done;
    } catch (_) {
      // Already reported to whoever requested the previous write.
    }
    write.started = true;
    try {
      await _replace(file, key, write.contents);
    } finally {
      if (identical(_pending[key], write)) _pending.remove(key);
    }
  }

  static Future<void> _replace(File file, String key, String contents) async {
    if (_unreadable.contains(key)) {
      // Deliberately not caught: without a copy the original must survive.
      await _keepCopy(file);
      _unreadable.remove(key);
    }

    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);

    // Virus scanners and cloud sync clients can lock the target briefly.
    for (var attempt = 1;; attempt++) {
      try {
        await temp.rename(file.path);
        return;
      } on FileSystemException catch (e) {
        if (attempt < 5) {
          await Future<void>.delayed(Duration(milliseconds: 40 * attempt));
          continue;
        }
        logWarning('Could not replace ${file.path}, writing directly: $e',
            tag: 'SafeFile');
        await file.writeAsString(contents, flush: true);
        await temp.delete();
        return;
      }
    }
  }

  static Future<void> _keepCopy(File file) async {
    if (!file.existsSync() || file.lengthSync() == 0) return;
    final stamp = DateTime.now()
        .toIso8601String()
        .split('.')
        .first
        .replaceAll(':', '-');
    final copy = await file.copy('${file.path}.$stamp.unreadable');
    logWarning('Kept unreadable file as ${copy.path}', tag: 'SafeFile');
  }
}

class _Write {
  _Write(this.contents);

  String contents;
  bool started = false;
  late final Future<void> done;
}
