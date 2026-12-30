import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myjob/dialogs/report_export_dialog.dart';
import 'package:myjob/constants/app_constants.dart';
import 'package:myjob/localization/app_localizations.dart';
import 'package:myjob/models/job_application.dart';
import 'package:myjob/models/job_cv_data.dart';
import 'package:myjob/models/pdf_document_type.dart';
import 'package:myjob/models/template_customization.dart';
import 'package:myjob/providers/applications_provider.dart';
import 'package:myjob/providers/pdf_presets_provider.dart';
import 'package:myjob/providers/user_data_provider.dart';
import 'package:myjob/screens/applications/application_editor_dialog.dart';
import 'package:myjob/screens/job_cv_editor/job_cv_editor_screen.dart';
import 'package:myjob/screens/settings/settings_screen.dart';
import 'package:myjob/services/auto_backup_service.dart';
import 'package:myjob/services/preferences_service.dart';
import 'package:myjob/services/settings_service.dart';
import 'package:myjob/services/storage_service.dart';
import 'package:myjob/services/update_service.dart';
import 'package:myjob/theme/app_theme.dart';
import 'package:myjob/widgets/pdf_editor/pdf_editor_controller.dart';
import 'package:myjob/widgets/pdf_editor/pdf_editor_sidebar.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

void main() {
  late Directory root;
  late AppLocalizations localizations;

  // The default test font is much wider than the real one
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    await font.load();
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      root = Directory.systemTemp.createTempSync('myjob_ui');
      Directory(p.join(root.path, 'applications')).createSync();
      StorageService.instance.userDataPathForTesting = root.path;
      localizations = AppLocalizations();
      await localizations.initialize(languageCode: 'de');
    });
    addTearDown(() => root.deleteSync(recursive: true));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: localizations),
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProvider(create: (_) => PdfPresetsProvider()),
        ChangeNotifierProvider(create: (_) => ApplicationsProvider()),
        ChangeNotifierProvider(create: (_) => UserDataProvider()),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    ));
    await tester.pump();
  }

  testWidgets('CV sections are reordered and moved to a new page in one list',
      (tester) async {
    final controller = PdfEditorController(
        initialCustomization: TemplateCustomization.modern());
    await pump(
      tester,
      PdfEditorSidebar(
        controller: controller,
        availableFonts: const [],
        documentType: PdfDocumentType.cv,
      ),
    );

    // Every section except the profile offers a page break
    expect(find.byTooltip('Auf neuer Seite beginnen'), findsNWidgets(5));
    await tester.tap(find.byTooltip('Auf neuer Seite beginnen').last);
    await tester.pump();
    expect(controller.customization.sectionPageBreaks.beforeEducation, isTrue);
    expect(find.text('Beginnt auf neuer Seite'), findsOneWidget);

    final handle = find.descendant(
        of: find.byKey(const ValueKey('education')),
        matching: find.byIcon(Icons.drag_indicator));
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -25));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.customization.effectiveSectionOrder.first, 'education');
    // At the top there is nothing to break away from
    expect(find.text('Beginnt auf neuer Seite'), findsNothing);

    await tester.tap(find.byTooltip('Standardreihenfolge wiederherstellen'));
    await tester.pump();
    expect(controller.customization.sectionOrder, isNull);

    controller.setLayoutPreset(LayoutPreset.twoColumn);
    await tester.pump();
    expect(find.byKey(const ValueKey('education')), findsNothing);

    controller.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('new application warns about long names and hidden characters',
      (tester) async {
    await pump(tester, const ApplicationEditorDialog());
    final company = find.byType(TextFormField).first;

    await tester.enterText(company, 'Müller GmbH');
    await tester.pump();
    expect(find.textContaining('unsichtbare Zeichen'), findsNothing);

    await tester.enterText(company, 'Foo\t${'x' * 60}');
    await tester.pump();
    expect(find.textContaining('unsichtbare Zeichen'), findsOneWidget);
    expect(find.textContaining('Lang (64 Zeichen)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('report export returns or clears the appointment date',
      (tester) async {
    ReportExportOptions? result;
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showDialog(
            context: context,
            builder: (_) =>
                ReportExportDialog(initialAppointment: DateTime(2026, 11, 15)),
          ),
          child: const Text('open'),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(find.text('Exportieren'));
    await tester.pumpAndSettle();
    expect(result!.lastAppointment, DateTime(2026, 11, 15));

    await open();
    await tester.tap(find.byTooltip('Datum entfernen'));
    await tester.pump();
    await tester.tap(find.text('Exportieren'));
    await tester.pumpAndSettle();
    expect(result!.lastAppointment, isNull);
  });

  testWidgets('automatic backup can be set up in the settings', (tester) async {
    final settings = SettingsService();
    final backups = AutoBackupService(settings);
    addTearDown(backups.dispose);
    await pump(
      tester,
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: backups),
          ChangeNotifierProvider(create: (_) => UpdateService()),
        ],
        child: const SettingsScreen(),
      ),
    );
    await tester.runAsync(() => settings.setBackupPath(root.path));
    await tester.pump();
    expect(find.text('Automatisches Backup'), findsOneWidget);
    expect(find.text('Häufigkeit'), findsNothing);

    final toggle = find.descendant(
        of: find.ancestor(
            of: find.text('Automatisches Backup'), matching: find.byType(Row)),
        matching: find.byType(Switch));
    await tester.runAsync(() async {
      await tester.tap(toggle);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(settings.autoBackupEnabled, isTrue);
    expect(
        find.text('Noch kein automatisches Backup vorhanden'), findsOneWidget);

    await tester.tap(find.text('Täglich'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Wöchentlich').last);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(settings.autoBackupIntervalDays, 7);

    // Cards collapse, and stay that way when the screen is opened again
    await tester.tap(find.text('Datenverwaltung'));
    await tester.pumpAndSettle();
    expect(find.text('Automatisches Backup'), findsNothing);
    expect(
        find.text('Noch kein automatisches Backup vorhanden'), findsOneWidget);
    expect(find.text(settings.backupPath!), findsOneWidget);
    expect(
        PreferencesService.instance.getBool(
            'profile_section_settings_data_management',
            defaultValue: true),
        isFalse);
    await tester.tap(find.text('Datenverwaltung'));
    await tester.pumpAndSettle();
    expect(find.text('Automatisches Backup'), findsOneWidget);
    // Let the pending saves finish before the folder is removed
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a field keeps a status changed before', (tester) async {
    final application = JobApplication(
      id: 'app-1',
      company: 'Firma',
      position: 'Dev',
      baseLanguage: DocumentLanguage.de,
      applicationDate: DateTime(2026, 1, 1, 10, 15),
    );
    await pump(
      tester,
      JobCvEditorScreen(
          application: application, cvData: JobCvData(), coverLetter: null),
    );
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.tap(find.byType(DropdownButtonFormField<ApplicationStatus>));
    await settle();
    await tester.tap(find.text('Beworben').last);
    await settle();

    // Typing inside the text must not move the cursor to the end
    final company = find.widgetWithText(TextFormField, 'Firma');
    await tester.showKeyboard(company);
    tester.testTextInput.updateEditingValue(const TextEditingValue(
        text: 'Fxirma', selection: TextSelection.collapsed(offset: 2)));
    await settle();
    final editable = tester.widget<EditableText>(find.descendant(
        of: find.widgetWithText(TextFormField, 'Fxirma'),
        matching: find.byType(EditableText)));
    expect(editable.controller.selection.baseOffset, 2);

    final saved = (await tester
            .runAsync(() => StorageService.instance.applications.loadAll()))!
        .single;
    expect(saved.company, 'Fxirma');
    expect(saved.status, ApplicationStatus.applied);
    expect(saved.safeStatusHistory.single.status, ApplicationStatus.applied);
    expect(saved.applicationDate, saved.safeStatusHistory.single.changedAt);
  });

  testWidgets('dividers use the border colour of the theme', (tester) async {
    for (final (theme, color) in [
      (AppTheme.darkTheme(Colors.green), AppColors.darkBorder),
      (AppTheme.lightTheme(Colors.green), AppColors.lightBorder),
    ]) {
      await tester.pumpWidget(MaterialApp(
          key: ValueKey(color), theme: theme, home: const Divider()));
      final box = tester.widget<DecoratedBox>(find.descendant(
          of: find.byType(Divider), matching: find.byType(DecoratedBox)));
      expect(((box.decoration as BoxDecoration).border! as Border).bottom.color,
          color);
    }
  });
}
