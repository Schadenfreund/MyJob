import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/preferences_service.dart';
import 'app_card.dart';
import 'expand_indicator.dart';

/// Collapsible card used for the sections of a screen
///
/// Provides consistent styling with:
/// - Collapsible header with icon, optional description and count badge
/// - Optional action button in header
/// - Smooth expand/collapse animation
/// - Accent color support for highlighting
/// - Persistence of expansion state via PreferencesService
class SectionCard extends StatefulWidget {
  const SectionCard({
    required this.title,
    required this.icon,
    required this.content,
    this.count = 0,
    this.description,
    this.cardId,
    this.actionLabel = 'Add',
    this.actionIcon = Icons.add,
    this.onActionPressed,
    this.initiallyExpanded = true,
    this.useAccentColor = false,
    this.collapsedPreview,
    super.key,
  });

  final String title;
  final IconData icon;
  final int count;
  final String? description;
  final Widget content;
  final String? cardId;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback? onActionPressed;
  final bool initiallyExpanded;
  final bool useAccentColor;
  /// Short summary shown while the card is collapsed.
  final Widget? collapsedPreview;

  @override
  State<SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<SectionCard> {
  late bool _isExpanded;
  final _prefs = PreferencesService.instance;

  @override
  void initState() {
    super.initState();
    // Preferences are normally loaded at startup, so the saved state applies
    // from the first frame
    _isExpanded = _savedState;
    _loadSavedState();
  }

  // The prefix predates the use of this card outside the profile screen and is
  // kept so that saved states stay valid.
  String get _prefKey => 'profile_section_${widget.cardId}';

  bool get _savedState => widget.cardId == null
      ? widget.initiallyExpanded
      : _prefs.getBool(_prefKey, defaultValue: widget.initiallyExpanded);

  /// Apply the saved state if preferences were not loaded yet
  Future<void> _loadSavedState() async {
    if (widget.cardId == null) return;

    await _prefs.initialize();
    if (mounted && _savedState != _isExpanded) {
      setState(() => _isExpanded = _savedState);
    }
  }

  /// Toggle expansion and save to preferences
  void _toggleExpanded() async {
    setState(() {
      _isExpanded = !_isExpanded;
    });

    // Save expanded state to preferences if card has an ID
    if (widget.cardId != null) {
      await _prefs.setBool(_prefKey, _isExpanded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor =
        widget.useAccentColor ? theme.colorScheme.primary : null;

    return AppCardContainer(
      padding: EdgeInsets.zero,
      useAccentBorder: widget.useAccentColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          InkWell(
            onTap: _toggleExpanded,
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDimensions.cardBorderRadius)),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              child: Row(
                children: [
                  // Icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (accentColor ?? theme.colorScheme.primary)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                          AppDimensions.inputBorderRadius),
                    ),
                    child: Icon(
                      widget.icon,
                      color: accentColor ?? theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Title
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(child: _buildTitle(theme, accentColor)),
                        const SizedBox(width: 8),
                        // Count badge
                        if (widget.count > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (accentColor ?? theme.colorScheme.primary)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${widget.count}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentColor ?? theme.colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Action button
                  if (widget.onActionPressed != null)
                    AppCardActionButton(
                      label: widget.actionLabel,
                      icon: widget.actionIcon,
                      onPressed: widget.onActionPressed!,
                      color: accentColor,
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  // Expand/collapse icon
                  ExpandIndicator(isExpanded: _isExpanded),
                ],
              ),
            ),
          ),
          // Content
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              children: [
                if (widget.collapsedPreview != null && !_isExpanded) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
                    child: widget.collapsedPreview,
                  ),
                ] else if (_isExpanded) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
                    child: widget.content,
                  ),
                ],
              ],
            ),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : (widget.collapsedPreview != null
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst),
            duration: AppDurations.medium,
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(ThemeData theme, Color? accentColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.title,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: accentColor,
            fontSize: 16,
          ),
        ),
        if (widget.description != null)
          Text(
            widget.description!,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
          ),
      ],
    );
  }
}
