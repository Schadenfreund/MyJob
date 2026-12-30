import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/constants/app_constants.dart';
import 'package:myjob/models/job_application.dart';
import 'package:myjob/models/notes_data.dart';
import 'package:myjob/services/application_statistics_markdown_service.dart';
import 'package:myjob/services/notes_statistics_markdown_service.dart';

JobApplication app(ApplicationStatus status, DateTime? applied,
        {List<StatusChange> history = const []}) =>
    JobApplication(
      id: '${status.name}-$applied',
      company: '${status.name}-${applied?.month}',
      position: 'Dev',
      baseLanguage: DocumentLanguage.de,
      status: status,
      applicationDate: applied,
      statusHistory: history,
    );

void main() {
  final applications = [
    for (final status in ApplicationStatus.values)
      for (final month in [3, 9, 6]) app(status, DateTime(2026, month, 1)),
  ];

  test('every table lists the most recent application first', () {
    for (final report in [
      ApplicationStatisticsMarkdownService.generateGermanMarkdown(
          applications: applications),
      ApplicationStatisticsMarkdownService.generateEnglishMarkdown(
          applications: applications),
    ]) {
      for (final status in ApplicationStatus.values) {
        if (status == ApplicationStatus.draft) continue;
        final positions = [
          for (final month in [9, 6, 3])
            report.indexOf('| ${status.name}-$month |')
        ];
        expect(positions, everyElement(isNonNegative), reason: status.name);
        expect(positions, orderedEquals([...positions]..sort()),
            reason: status.name);
      }
    }
  });

  test('German report uses the requested sections and summary rows', () {
    final report = ApplicationStatisticsMarkdownService.generateGermanMarkdown(
      applications: applications,
      lastAppointment: DateTime(2026, 6, 1, 14, 30),
    );
    var position = -1;
    for (final text in [
      '## Auf einen Blick',
      '| Bewerbungen gesamt | 15 |', // without the 3 drafts
      // June (same day) and September of the five submitted states
      '| Neue Bewerbungen seit dem letzten Termin (01.06.2026) | 10 |',
      '| Aktuell im Bewerbungsprozess | 3 |',
      '| Rückmeldung ausstehend | 3 |',
      '| Erfolgreich | 3 |',
      '| Abgelehnt | 3 |',
      '| Keine Rückmeldung / keine Reaktion | 3 |',
      '| *Vorstellungsgespräche bisher* | *3* |',
      '## Aktive Bewerbungen (6)',
      '### Aktuell im Bewerbungsprozess (3)',
      '### Rückmeldung ausstehend (3)',
      '## Abgeschlossene Bewerbungen (9)',
      'Abgelehnt (3)',
      'Keine Rückmeldung / keine Reaktion (3)',
    ]) {
      final next = report.indexOf(text, position + 1);
      expect(next, greaterThan(position), reason: text);
      position = next;
    }
  });

  test('without an appointment date the row is left out', () {
    final report = ApplicationStatisticsMarkdownService.generateGermanMarkdown(
        applications: applications);
    expect(report, isNot(contains('letzten Termin')));
  });

  group('application date', () {
    final created = DateTime(2026, 1, 1, 10, 15);
    final sent = DateTime(2026, 2, 1, 9);

    test('is set when a draft is submitted', () {
      final result = app(ApplicationStatus.draft, created)
          .withStatusChange(ApplicationStatus.applied, at: sent);
      expect(result.applicationDate, sent);
    });

    test('keeps a date the user picked', () {
      final result = app(ApplicationStatus.draft, DateTime(2026, 1, 1))
          .withStatusChange(ApplicationStatus.applied, at: sent);
      expect(result.applicationDate, DateTime(2026, 1, 1));
    });

    test('does not move when returning to applied later', () {
      final result = app(ApplicationStatus.draft, created)
          .withStatusChange(ApplicationStatus.applied, at: sent)
          .withStatusChange(ApplicationStatus.interviewing)
          .withStatusChange(ApplicationStatus.applied);
      expect(result.applicationDate, sent);
    });

    test('is corrected in reports for data of older versions', () {
      final old = app(ApplicationStatus.applied, created, history: [
        StatusChange(status: ApplicationStatus.applied, changedAt: sent)
      ]);
      expect(old.submittedDate, sent);
    });
  });

  test('pipes and line breaks in names keep the tables intact', () {
    final tricky = app(ApplicationStatus.applied, DateTime(2026))
        .copyWith(company: 'A|B\nC', position: r'Dev \| Remote', location: '');
    final row = ApplicationStatisticsMarkdownService.generateGermanMarkdown(
            applications: [tricky])
        .split('\n')
        .singleWhere((l) => l.contains('Dev'));
    expect(row, contains(r'| A\|B C | Dev \\\| Remote | - |'));

    final notes = NotesStatisticsMarkdownService.generateGermanMarkdown(notes: [
      NoteItem(
          id: '1',
          title: 'X | Y',
          type: NoteType.todo,
          createdAt: DateTime(2026)),
    ]);
    final noteRows =
        notes.split('\n').where((l) => l.startsWith('|') && l.contains('X'));
    expect(noteRows, isNotEmpty);
    expect(noteRows, everyElement(contains(r'X \| Y')));
  });

  test('optional text fields can be cleared', () {
    final original = app(ApplicationStatus.draft, null)
        .copyWith(location: 'Berlin', notes: 'x');
    expect(original.copyWith(location: null).location, isNull);
    expect(original.copyWith(location: null).notes, 'x');
  });
}
