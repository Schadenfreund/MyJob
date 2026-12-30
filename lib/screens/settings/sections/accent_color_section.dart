import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../services/settings_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/selectable_option_button.dart';
import '../widgets/settings_widgets.dart';

class AccentColorSection extends StatelessWidget {
  const AccentColorSection({super.key});

  static const _colors = [
    ('color_blue', AppColors.lightPrimary),
    ('color_green', AppColors.lightSuccess),
    ('color_cyan', AppColors.lightInfo),
    ('color_orange', AppColors.lightWarning),
    ('color_red', AppColors.lightDanger),
  ];

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<AppLocalizations>();
    final settings = context.watch<SettingsService>();
    final current = settings.accentColor;
    final hex =
        '#${current.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
    final name = _colors
        .where((c) => c.$2.toARGB32() == current.toARGB32())
        .map((c) => loc.tr(c.$1))
        .firstOrNull;

    return SectionCard(
      cardId: 'settings_accent_color',
      title: loc.tr('accent_color'),
      icon: Icons.palette_outlined,
      collapsedPreview: AppChipSummary(
          chips: [AppChip(icon: Icons.circle, label: name ?? hex)]),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsCurrentValue(
            badge: DecoratedBox(
              decoration: BoxDecoration(
                color: current,
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4), width: 2),
              ),
            ),
            label: loc.tr('current_color'),
            value: hex,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (labelKey, color) in _colors)
                SelectableOptionButton(
                  label: loc.tr(labelKey),
                  swatch: color,
                  isSelected: current.toARGB32() == color.toARGB32(),
                  onTap: () => settings.setAccentColor(color),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
