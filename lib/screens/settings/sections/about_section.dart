import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/app_constants.dart';
import '../../../localization/app_localizations.dart';
import '../../../providers/applications_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/platform_utils.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_card.dart';
import '../widgets/settings_widgets.dart';

/// App version and number of applications.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final loc = context.watch<AppLocalizations>();
    final total = context.select<ApplicationsProvider, int>(
        (provider) => provider.allApplications.length);

    final totalLabel = loc.tr(
        total == 1 ? 'job_application_created' : 'job_applications_created');

    return SectionCard(
      cardId: 'settings_about',
      title: AppInfo.appName,
      description: loc.tr('version_label', {'version': AppInfo.version}),
      icon: Icons.work_outline,
      collapsedPreview: AppChipSummary(
          chips: [AppChip(icon: Icons.work, label: '$total $totalLabel')]),
      content: SettingsAccentPanel(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work, size: 32, color: accent),
            const SizedBox(width: AppSpacing.md),
            Text(
              '$total',
              style: theme.textTheme.displayMedium
                  ?.copyWith(fontWeight: FontWeight.bold, color: accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Text(
                totalLabel,
                style: theme.textTheme.titleLarge
                    ?.copyWith(color: theme.textTheme.bodyMedium?.color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Closing note with the support link.
class SupportFooter extends StatelessWidget {
  const SupportFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = context.watch<AppLocalizations>();

    return Center(
      child: Column(
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${loc.tr('made_with_love')} '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.favorite,
                    size: 16, color: theme.colorScheme.primary),
              ),
              TextSpan(text: ' ${loc.tr('for_you_to_enjoy')}'),
            ]),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            loc.tr('support_development'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCardActionButton(
            onPressed: () => PlatformUtils.openUrl(
                'https://www.paypal.com/paypalme/ivburic'),
            label: loc.tr('support'),
            isFilled: true,
          ),
        ],
      ),
    );
  }
}
