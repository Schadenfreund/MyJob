import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The arrow of everything that expands and collapses: neutral in colour, and
/// turning when [isExpanded] changes.
class ExpandIndicator extends StatelessWidget {
  const ExpandIndicator({required this.isExpanded, this.size = 20, super.key});

  final bool isExpanded;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: isExpanded ? 0.5 : 0,
      duration: AppDurations.medium,
      curve: Curves.easeInOut,
      child: Icon(
        Icons.keyboard_arrow_down,
        size: size,
        color: Theme.of(context)
            .textTheme
            .bodySmall
            ?.color
            ?.withValues(alpha: 0.6),
      ),
    );
  }
}
