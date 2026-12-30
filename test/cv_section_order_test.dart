import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/models/template_customization.dart';

void main() {
  const all = {
    'profile',
    'skills',
    'experience',
    'education',
    'languages',
    'interests',
  };

  test('settings without a custom order keep the layout default', () {
    for (final preset in LayoutPreset.values) {
      final original = preset.toCustomization();
      final loaded = TemplateCustomization.fromJson(original.toJson());
      expect(loaded.sectionOrder, isNull);
      expect(loaded.effectiveSectionOrder, original.defaultSectionOrder);
      expect(loaded.effectiveSectionOrder.toSet(), all);
    }
  });

  test('education can move below languages and survives saving', () {
    var custom = TemplateCustomization.modern();
    final order = custom.effectiveSectionOrder;
    custom = custom.moveSection(
        all, order.indexOf('education'), order.indexOf('languages') + 1);
    expect(
        TemplateCustomization.fromJson(custom.toJson()).effectiveSectionOrder, [
      'profile',
      'skills',
      'interests',
      'languages',
      'education',
      'experience',
    ]);
    expect(
        custom.copyWith(resetSectionOrder: true).effectiveSectionOrder, order);
  });

  test('moving skips sections that are not shown', () {
    final custom = TemplateCustomization.modern()
        .moveSection({'profile', 'languages', 'education'}, 2, 1);
    expect(custom.effectiveSectionOrder, [
      'profile',
      'skills',
      'interests',
      'education',
      'experience',
      'languages',
    ]);
  });

  test('switching the design keeps language, order and photo settings', () {
    final current = TemplateCustomization.modern()
        .copyWith(
          language: 'de',
          showProfilePhoto: false,
          sectionPageBreaks: const SectionPageBreaks(beforeEducation: true),
        )
        .moveSection(all, 5, 0);
    for (final preset in LayoutPreset.values) {
      final result = preset.applyTo(current);
      expect(LayoutPreset.fromCustomization(result), preset);
      expect(result.marginPreset, preset.toCustomization().marginPreset);
      expect(result.language, 'de');
      expect(result.sectionOrder, current.sectionOrder);
      expect(result.showProfilePhoto, isFalse);
      expect(result.sectionPageBreaks.beforeEducation, isTrue);
    }
    expect(
        LayoutPreset.compact
            .applyTo(TemplateCustomization.modern())
            .sectionOrder,
        isNull);
  });

  test('damaged stored orders are repaired', () {
    TemplateCustomization load(Object? order) => TemplateCustomization.fromJson(
        {...TemplateCustomization.modern().toJson(), 'sectionOrder': order});
    expect(load('x').sectionOrder, isNull);
    expect(load(['unknown', 3]).sectionOrder, isNull);
    final repaired = load(['education', 'education', 'nope']);
    expect(repaired.effectiveSectionOrder.first, 'education');
    expect(repaired.effectiveSectionOrder.length, all.length);
  });
}
