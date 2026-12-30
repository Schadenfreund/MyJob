import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Pill-shaped button for picking one of several options, with a round badge
/// showing either a [code] (such as a language) or a [swatch] colour.
class SelectableOptionButton extends StatelessWidget {
  const SelectableOptionButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.code,
    this.swatch,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String? code;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = swatch ?? theme.colorScheme.primary;
    final borderColor = AppColors.getColor(
        context, AppColors.lightBorder, AppColors.darkBorder);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: AppDurations.quick,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : borderColor.withValues(alpha: 0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            swatch != null
                ? _buildSwatch(swatch!)
                : _buildCode(theme, color, code ?? ''),
            const SizedBox(width: 10),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? color
                    : theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwatch(Color color) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isSelected
            ? const Icon(Icons.check, color: Colors.white, size: 16)
            : null,
      );

  Widget _buildCode(ThemeData theme, Color color, String code) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : theme.colorScheme.surfaceContainerHighest,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.6)
                : theme.dividerColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Text(
          code.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: isSelected
                ? color
                : theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            fontSize: 10,
          ),
        ),
      );
}
