import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/models/cv_data.dart';
import 'package:myjob/models/template_customization.dart';
import 'package:myjob/models/template_style.dart';
import 'package:myjob/services/pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cv = CvData(
    id: '1',
    name: 'x',
    profile: 'Text',
    skills: ['Dart'],
    interests: ['Lesen'],
    experiences: [
      Experience(company: 'Firma', title: 'Dev', startDate: '2020')
    ],
  );

  Future<int> pages(TemplateCustomization customization) async {
    final bytes = await PdfService.instance.generateCvPdf(
        cv, TemplateStyle.defaultStyle,
        customization: customization);
    return RegExp(r'/Type\s*/Page\b(?!s)')
        .allMatches(latin1.decode(bytes))
        .length;
  }

  for (final preset in LayoutPreset.values) {
    final base = preset.toCustomization();
    if (!base.supportsSectionOrder) continue;

    test('page breaks work for ${preset.name}', () async {
      expect(await pages(base), 1);
      for (final section in ['skills', 'interests', 'experience']) {
        final custom = base.copyWith(
            sectionPageBreaks: const SectionPageBreaks().toggled(section));
        expect(await pages(custom), 2, reason: section);
        // On top, the header must not end up alone on a page
        expect(await pages(custom.copyWith(sectionOrder: [section])), 1,
            reason: '$section first');
      }
    });
  }
}
