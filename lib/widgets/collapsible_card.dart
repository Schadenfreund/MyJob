import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/preferences_service.dart';
import 'app_card.dart';
import 'expand_indicator.dart';

/// Status indicator for collapsible cards
enum CollapsibleCardStatus {
  configured,
  needsAttention,
  unconfigured,
}

/// A collapsible card widget with animations and state management.
/// Centralized to match MyTemplate design guide.
/// Supports persistence of expansion state via PreferencesService.
class CollapsibleCard extends StatefulWidget {
  const CollapsibleCard({
    required this.title,
    required this.subtitle,
    required this.collapsedSummary,
    required this.expandedContent,
    super.key,
    this.cardId,
    this.status,
    this.initiallyCollapsed = true,
    this.onExpandedChanged,
    this.cardDecoration, // Maintained for transition, but internal prefers AppCardContainer
  });

  final String? cardId;
  final BoxDecoration? cardDecoration;
  final String title;
  final String subtitle;
  final Widget collapsedSummary;
  final Widget expandedContent;
  final CollapsibleCardStatus? status;
  final bool initiallyCollapsed;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<CollapsibleCard> {
  late bool _isExpanded;
  final _prefs = PreferencesService.instance;

  @override
  void initState() {
    super.initState();
    // Initialize with default value immediately to prevent LateInitializationError
    _isExpanded = !widget.initiallyCollapsed;
    // Then load saved state asynchronously
    _loadSavedState();
  }

  /// Load expansion state from preferences
  Future<void> _loadSavedState() async {
    if (widget.cardId == null) return;

    await _prefs.initialize();
    final prefKey = 'card_expanded_${widget.cardId}';
    final savedState =
        _prefs.getBool(prefKey, defaultValue: !widget.initiallyCollapsed);

    if (mounted && savedState != _isExpanded) {
      setState(() {
        _isExpanded = savedState;
      });
    }
  }

  void _toggleExpanded() async {
    setState(() {
      _isExpanded = !_isExpanded;
      widget.onExpandedChanged?.call(_isExpanded);
    });

    // Save expanded state to preferences if card has an ID
    if (widget.cardId != null) {
      final prefKey = 'card_expanded_${widget.cardId}';
      await _prefs.setBool(prefKey, _isExpanded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCardContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _toggleExpanded,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.cardBorderRadius)),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    if (widget.status != null) ...[
                      _buildStatusIndicator(widget.status!),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(
                                  widget.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: theme.textTheme.bodySmall?.color
                                      ?.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ExpandIndicator(isExpanded: _isExpanded),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: _buildCollapsedContent(),
            secondChild: _buildExpandedContent(),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppDurations.medium,
            sizeCurve: Curves.easeInOut,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(CollapsibleCardStatus status) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color color;
    final IconData icon;

    switch (status) {
      case CollapsibleCardStatus.configured:
        color = colorScheme.primary;
        icon = Icons.check_circle_rounded;
      case CollapsibleCardStatus.needsAttention:
        color = colorScheme.error;
        icon = Icons.warning_rounded;
      case CollapsibleCardStatus.unconfigured:
        color = colorScheme.outline;
        icon = Icons.circle_outlined;
    }

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildCollapsedContent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: widget.collapsedSummary,
    );
  }

  Widget _buildExpandedContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: widget.expandedContent,
    );
  }
}
