import 'package:path/path.dart' as p;

/// Where the zip entry [name] belongs below [destination], or null if the entry
/// would end up outside of it (path traversal).
String? safeExtractionPath(String destination, String name) {
  final segments = name.split(RegExp(r'[/\\]'));
  if (segments.contains('..') || name.contains(':')) return null;
  final target = p.normalize(p.join(destination, p.joinAll(segments)));
  return p.isWithin(destination, target) ? target : null;
}
