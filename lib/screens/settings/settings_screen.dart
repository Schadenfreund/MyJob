import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../localization/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../utils/ui_utils.dart';
import '../../widgets/update_card.dart';
import 'sections/about_section.dart';
import 'sections/accent_color_section.dart';
import 'sections/data_management_section.dart';
import 'sections/language_section.dart';

/// Settings screen: a list of collapsible cards, one per section.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _gap = SizedBox(height: AppSpacing.lg);

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<AppLocalizations>();

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UIUtils.buildSectionHeader(
              context,
              title: loc.tr('settings_title'),
              subtitle: loc.tr('settings_subtitle'),
              icon: Icons.settings_outlined,
            ),
            _gap,
            const AccentColorSection(),
            _gap,
            const LanguageSection(),
            _gap,
            const DataManagementSection(),
            _gap,
            const UpdateCard(),
            _gap,
            const AboutSection(),
            const SizedBox(height: AppSpacing.xl),
            const SupportFooter(),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
