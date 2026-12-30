import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../services/settings_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/dialog_utils.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/selectable_option_button.dart';
import '../widgets/settings_widgets.dart';

class LanguageSection extends StatelessWidget {
  const LanguageSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = context.watch<AppLocalizations>();
    final accent = theme.colorScheme.primary;
    final currentCode = loc.currentLanguageCode;
    final currentName = loc.currentLanguage?.name ?? currentCode.toUpperCase();

    return SectionCard(
      cardId: 'settings_language',
      title: loc.tr('language_title'),
      icon: Icons.translate_outlined,
      collapsedPreview: AppChipSummary(
          chips: [AppChip(icon: Icons.language, label: currentName)]),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsCurrentValue(
            badge: CircleAvatar(
              backgroundColor: accent.withValues(alpha: 0.15),
              child: Text(
                currentCode.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                  fontSize: 11,
                ),
              ),
            ),
            label: loc.tr('current_language'),
            value: currentName,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final language in loc.availableLanguages)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SelectableOptionButton(
                      label: language.name,
                      code: language.code,
                      isSelected: language.code == currentCode,
                      onTap: () => _select(context, language.code),
                    ),
                    if (!language.isBuiltIn)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        color: theme.colorScheme.error,
                        tooltip: loc.tr('delete_language'),
                        onPressed: () => _delete(context, language),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppCardActionButton(
            onPressed: () => _import(context),
            icon: Icons.upload_file_outlined,
            label: loc.tr('import_language_file'),
          ),
        ],
      ),
    );
  }

  Future<void> _select(BuildContext context, String code) async {
    final settings = context.read<SettingsService>();
    if (await context.loc.setLanguage(code)) {
      await settings.setAppLanguage(code);
    }
  }

  Future<void> _import(BuildContext context) async {
    final loc = context.loc;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      dialogTitle: loc.tr('select_language_file'),
    );
    final path = result?.files.single.path;
    if (path == null) return;

    final imported = await loc.importLocaleFile(path);
    if (!context.mounted) return;
    if (imported != null) {
      context.showSuccessSnackBar(
          loc.tr('language_import_success', {'name': imported.name}));
    } else {
      context.showErrorSnackBar(loc.tr('language_import_failed'));
    }
  }

  Future<void> _delete(BuildContext context, LanguageInfo language) async {
    final loc = context.loc;
    final settings = context.read<SettingsService>();
    final confirmed = await DialogUtils.showDeleteConfirmation(
      context,
      title: loc.tr('delete_language'),
      message: loc.tr('delete_language_confirm', {'name': language.name}),
      confirmLabel: loc.tr('delete_language'),
      icon: Icons.translate_outlined,
    );
    if (!confirmed) return;

    // Deleting the current language switches the app to another one
    final wasSelected = loc.currentLanguageCode == language.code;
    await loc.deleteCustomLocale(language.code);
    if (wasSelected) await settings.setAppLanguage(loc.currentLanguageCode);
  }
}
