import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'constants/app_constants.dart';
import 'theme/app_theme.dart';
import 'providers/app_state.dart';
import 'providers/applications_provider.dart';
import 'providers/templates_provider.dart';
import 'providers/user_data_provider.dart';
import 'providers/pdf_presets_provider.dart';
import 'providers/notes_provider.dart';
import 'services/auto_backup_service.dart';
import 'services/backup_service.dart';
import 'services/preferences_service.dart';
import 'services/settings_service.dart';
import 'services/log_service.dart';
import 'services/migration_service.dart';
import 'services/update_service.dart';
import 'widgets/custom_titlebar.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/applications/applications_screen.dart';
import 'screens/notes/notes_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'localization/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final packageInfo = await PackageInfo.fromPlatform();
  AppInfo.version = packageInfo.version;

  // Initialize logging service first
  await LogService.instance.init();
  await LogService.instance.cleanOldLogs(keepDays: 7);
  logInfo('Application starting', tag: 'App');

  // Keep unexpected errors in the log file so users can report them
  final defaultOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    logError('Unhandled Flutter error',
        error: details.exception, stackTrace: details.stack, tag: 'App');
    defaultOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logError('Unhandled error',
        error: error, stackTrace: stackTrace, tag: 'App');
    return false;
  };

  await BackupService.instance.recoverInterruptedRestore();

  // Run migration if needed (convert old user_data.json to new structure)
  final migrated = await MigrationService.instance.migrateIfNeeded();
  if (migrated) {
    logInfo('User data migrated to bilingual structure', tag: 'Migration');
  }

  // Initialize window manager
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    size: Size(1200, 800),
    minimumSize: Size(800, 600),
    maximumSize: Size(2560, 1440), // Allow large screens
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
    await windowManager.setResizable(true); // Ensure window is resizable
  });

  // Load before the first frame: theme, language and collapsed cards depend
  // on these
  await PreferencesService.instance.initialize();
  final settings = SettingsService();
  await settings.loadSettings();

  runApp(MyJobApp(settings: settings));
}

class MyJobApp extends StatelessWidget {
  const MyJobApp({super.key, required this.settings});

  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(
            lazy: false, create: (_) => AutoBackupService(settings)..start()),
        ChangeNotifierProvider(create: (_) => AppState()),
        ChangeNotifierProvider(create: (_) => UserDataProvider()..loadAll()),
        ChangeNotifierProvider(create: (_) => TemplatesProvider()..loadAll()),
        ChangeNotifierProvider(
            create: (_) => ApplicationsProvider()..loadApplications()),
        ChangeNotifierProvider(
            create: (_) => PdfPresetsProvider()..loadPresets()),
        ChangeNotifierProvider(create: (_) => NotesProvider()..loadNotes()),
        ChangeNotifierProvider(create: (_) => UpdateService()),
        ChangeNotifierProvider(create: (_) => AppLocalizations()),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'MyJob',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(settings.accentColor),
            darkTheme: AppTheme.darkTheme(settings.accentColor),
            themeMode: settings.themeMode,
            // Disable semantics tree to prevent Flutter Windows AXTree errors
            builder: (context, child) => ExcludeSemantics(child: child!),
            home: const MainNavigationScreen(),
          );
        },
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentTabIndex = 0;
  bool _localizationInitialized = false;

  // Tabs built dynamically for localization
  List<TabInfo> _buildTabs(BuildContext context) {
    final loc = context.read<AppLocalizations>();
    return [
      TabInfo(
        label: loc.tr('tab_profile'),
        icon: Icons.person_outline,
        activeIcon: Icons.person,
      ),
      TabInfo(
        label: loc.tr('tab_job_applications'),
        icon: Icons.work_outline,
        activeIcon: Icons.work,
      ),
      TabInfo(
        label: loc.tr('tab_notes'),
        icon: Icons.sticky_note_2_outlined,
        activeIcon: Icons.sticky_note_2,
      ),
      TabInfo(
        label: loc.tr('tab_settings'),
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
      ),
    ];
  }

  // Screen widgets for each tab
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const ProfileScreen(),
      const ApplicationsScreen(),
      const NotesScreen(),
      const SettingsScreen(),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_localizationInitialized) {
      _localizationInitialized = true;
      final settings = context.read<SettingsService>();
      final loc = context.read<AppLocalizations>();
      loc.initialize(languageCode: settings.appLanguage);

      // Wire language sync once: switching profiles also switches the app UI language.
      context.read<UserDataProvider>().setLanguageSwitchCallback((code) async {
        final switched = await loc.setLanguage(code);
        if (switched) await settings.setAppLanguage(code);
      });
    }
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentTabIndex = index;
    });
    // Also update AppState provider
    context.read<AppState>().setNavIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final appState = context.watch<AppState>();
    // Watch localization so UI rebuilds on language change
    final loc = context.watch<AppLocalizations>();

    // Wait for localization to initialize before showing content
    if (!loc.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Sync with AppState changes (e.g., from other parts of the app)
    if (appState.currentNavIndex != _currentTabIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _currentTabIndex = appState.currentNavIndex;
          });
        }
      });
    }

    return Scaffold(
      body: Column(
        children: [
          // Custom titlebar with integrated tabs
          CustomTitleBar(
            title: 'MyJob',
            iconAssetPath: 'assets/Icon.png',
            accentColor: settings.accentColor,
            isDarkMode: settings.themeMode == ThemeMode.dark,
            onThemeToggle: settings.toggleTheme,
            tabs: _buildTabs(context),
            currentTabIndex: _currentTabIndex,
            onTabChanged: _onTabChanged,
          ),
          // Main content
          Expanded(
            child: _screens[_currentTabIndex],
          ),
        ],
      ),
    );
  }
}
