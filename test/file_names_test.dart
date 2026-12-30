import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/constants/app_constants.dart';
import 'package:path/path.dart' as p;

void main() {
  String folder(String company, String position) =>
      FileConfig.applicationFolderName(
        date: '2026-12-30',
        company: company,
        position: position,
        id: 'abcd1234-ffff',
      );

  test('normal names stay readable, including umlauts', () {
    expect(folder('Müller Straße', 'Entwickler (m/w/d)'),
        '2026-12-30_Müller Straße_Entwickler mwd_abcd1234');
  });

  test('awkward input always gives folders and files that can be created', () {
    final root = Directory.systemTemp.createTempSync('myjob_names');
    addTearDown(() => root.deleteSync(recursive: true));

    for (final name in [
      'Foo\tBar\r\nBaz',
      'A' * 300,
      'Wort ' * 60,
      'a\u00A0b\u200B\u00ADc\u2028d',
      '<>:"/\\|?*',
      'CON',
      'Ende. . .',
      '🚀 Rocket 🚀' * 20,
      '   ',
    ]) {
      final dir = Directory(p.join(root.path, folder(name, name)))
        ..createSync();
      final file = FileConfig.applicationDocumentName(
          company: name, position: name, type: 'CoverLetter');
      File(p.join(dir.path, '$file.pdf')).writeAsStringSync('x');

      expect(p.basename(dir.path).length, lessThanOrEqualTo(75));
      expect(file.length, lessThanOrEqualTo(155));
      expect(FileConfig.hasHiddenCharacters(p.basename(dir.path)), isFalse);
      expect(FileConfig.hasHiddenCharacters(file), isFalse);
      expect(dir.listSync().map((e) => p.basename(e.path)), ['$file.pdf']);
    }
  });

  test('hidden characters are detected and removed', () {
    expect(FileConfig.hasHiddenCharacters('Foo\u200BBar'), isTrue);
    expect(FileConfig.hasHiddenCharacters('Müller & Söhne (m/w/d)'), isFalse);
    expect(FileConfig.cleanText(' Foo\t\u200BBar\n'), 'Foo Bar');
  });
}
