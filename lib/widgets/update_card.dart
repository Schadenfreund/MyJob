import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../models/update_info.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../dialogs/changelog_dialog.dart';
import 'app_card.dart';
import 'section_card.dart';

/// Card widget for checking and installing app updates
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<AppLocalizations>();
    final service = context.watch<UpdateService>();

    return SectionCard(
      cardId: 'settings_updates',
      title: loc.tr('software_updates'),
      description: loc.tr('check_for_new_versions'),
      icon: Icons.system_update_outlined,
      collapsedPreview: _buildSummary(context, loc, service),
      content: SizedBox(
        width: double.infinity,
        child: _buildContent(context, service),
      ),
    );
  }

  Widget _buildSummary(
      BuildContext context, AppLocalizations loc, UpdateService service) {
    final version = service.updateInfo?.version ?? '';
    final status = switch (service.state) {
      UpdateState.idle => null,
      UpdateState.checking => AppChip(
          icon: Icons.refresh, label: loc.tr('checking_for_updates')),
      UpdateState.upToDate =>
        AppChip(icon: Icons.check_circle_outline, label: loc.tr('up_to_date')),
      UpdateState.error => AppChip(
          icon: Icons.error_outline,
          label: service.errorMessage ?? '',
          color: Theme.of(context).colorScheme.error,
        ),
      _ => AppChip(
          icon: Icons.new_releases_outlined,
          label: loc.tr('new_version_available', {'version': version}),
        ),
    };

    return AppChipSummary(chips: [
      AppChip(
        icon: Icons.info_outline,
        label: loc.tr('version_label', {'version': service.currentVersion}),
      ),
      if (status != null) status,
    ]);
  }

  Widget _buildContent(BuildContext context, UpdateService updateService) {
    switch (updateService.state) {
      case UpdateState.idle:
        return _IdleState(updateService: updateService);
      case UpdateState.checking:
        return const _CheckingState();
      case UpdateState.upToDate:
        return _UpToDateState(updateService: updateService);
      case UpdateState.available:
        return _UpdateAvailableState(updateService: updateService);
      case UpdateState.downloading:
        return _DownloadingState(updateService: updateService);
      case UpdateState.verifying:
        return const _VerifyingState();
      case UpdateState.extracting:
        return const _ExtractingState();
      case UpdateState.readyToInstall:
        return _ReadyToInstallState(updateService: updateService);
      case UpdateState.installing:
        return const _InstallingState();
      case UpdateState.error:
        return _ErrorState(updateService: updateService);
    }
  }
}

class _IdleState extends StatelessWidget {
  final UpdateService updateService;

  const _IdleState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _VersionInfo(version: updateService.currentVersion),
        const SizedBox(height: AppSpacing.md),
        AppCardActionButton(
          label: context.tr('check_for_updates'),
          icon: Icons.refresh,
          onPressed: () => updateService.checkForUpdates(),
        ),
      ],
    );
  }
}

class _CheckingState extends StatelessWidget {
  const _CheckingState();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();

    return Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(settings.accentColor),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          context.tr('checking_for_updates'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _UpToDateState extends StatelessWidget {
  final UpdateService updateService;

  const _UpToDateState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Text(
              context.tr('up_to_date'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        _VersionInfo(version: updateService.currentVersion),
        if (updateService.lastCheckTime != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.tr('last_checked', {'time': _formatTime(context, updateService.lastCheckTime!)}),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppCardActionButton(
          label: context.tr('check_again'),
          icon: Icons.refresh,
          onPressed: () => updateService.checkForUpdates(force: true),
        ),
      ],
    );
  }

  String _formatTime(BuildContext context, DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return context.tr('just_now');
    if (diff.inMinutes < 60) return context.tr('minutes_ago', {'count': '${diff.inMinutes}'});
    if (diff.inHours < 24) return context.tr('hours_ago', {'count': '${diff.inHours}'});
    return '${time.day}.${time.month}.${time.year}';
  }
}

class _UpdateAvailableState extends StatelessWidget {
  final UpdateService updateService;

  const _UpdateAvailableState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsService>();
    final updateInfo = updateService.updateInfo!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // New version badge
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: settings.accentColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppDimensions.inputBorderRadius),
            border: Border.all(
              color: settings.accentColor.withOpacity(0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.new_releases_outlined,
                size: 16,
                color: settings.accentColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                context.tr('new_version_available', {'version': updateInfo.version}),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: settings.accentColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Update details
        AppCardInfoRow(
          label: context.tr('current_version'),
          value: 'v${updateService.currentVersion}',
        ),
        AppCardInfoRow(
          label: context.tr('new_version'),
          value: 'v${updateInfo.version}',
        ),
        AppCardInfoRow(
          label: context.tr('download_size'),
          value: updateInfo.formattedSize,
        ),
        AppCardInfoRow(
          label: context.tr('released'),
          value: updateInfo.formattedDate,
        ),

        // Changelog preview
        if (updateInfo.changelog.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _ChangelogPreview(
            changelog: updateInfo.changelog,
            version: updateInfo.version,
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        // Action buttons
        Row(
          children: [
            AppCardActionButton(
              label: context.tr('download_update'),
              icon: Icons.download,
              isFilled: true,
              onPressed: () => updateService.downloadUpdate(),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppCardActionButton(
              label: context.tr('later'),
              onPressed: () => updateService.reset(),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChangelogPreview extends StatelessWidget {
  final String changelog;
  final String version;

  const _ChangelogPreview({
    required this.changelog,
    required this.version,
  });

  // Parses **bold** and `code` inline markers into TextSpans.
  static List<TextSpan> _parseInline(
      String text, TextStyle base, TextStyle bold, TextStyle code) {
    final spans = <TextSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*|`(.+?)`');
    int last = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start), style: base));
      }
      if (match.group(1) != null) {
        spans.add(TextSpan(text: match.group(1), style: bold));
      } else {
        spans.add(TextSpan(text: match.group(2), style: code));
      }
      last = match.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = context.read<SettingsService>().accentColor;

    final baseStyle = theme.textTheme.bodySmall ?? const TextStyle();
    final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w600);
    final codeStyle = baseStyle.copyWith(fontFamily: 'monospace', color: accentColor);

    // Show the first 3 bullet points — skip headers and dividers
    final bulletLines = changelog
        .split('\n')
        .where((l) => l.trim().startsWith('- ') || l.trim().startsWith('* '))
        .take(3)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(AppDimensions.inputBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('whats_new'),
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (bulletLines.isEmpty)
            Text(
              changelog.split('\n').firstWhere((l) => l.trim().isNotEmpty,
                  orElse: () => ''),
              style: baseStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          else
            ...bulletLines.map((raw) {
              final spans = _parseInline(raw.trim().substring(2), baseStyle, boldStyle, codeStyle);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.only(top: 5, right: AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(children: spans),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: AppSpacing.xs),
          InkWell(
            onTap: () => _showFullChangelog(context),
            child: Text(
              context.tr('view_full_changelog'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFullChangelog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => ChangelogDialog(
        changelog: changelog,
        version: version,
      ),
    );
  }
}

class _DownloadingState extends StatelessWidget {
  final UpdateService updateService;

  const _DownloadingState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsService>();
    final progress = updateService.downloadProgress;
    final percentage = (progress * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('downloading_update', {'percentage': percentage}),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            TextButton(
              onPressed: () => updateService.cancelDownload(),
              child: Text(
                context.tr('cancel'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: settings.accentColor.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation(settings.accentColor),
            minHeight: 8,
          ),
        ),
        if (updateService.updateInfo != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            updateService.updateInfo!.formattedSize,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _VerifyingState extends StatelessWidget {
  const _VerifyingState();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();

    return Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(settings.accentColor),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          context.tr('verifying_update'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ExtractingState extends StatelessWidget {
  const _ExtractingState();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();

    return Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(settings.accentColor),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          context.tr('preparing_update'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ReadyToInstallState extends StatelessWidget {
  final UpdateService updateService;

  const _ReadyToInstallState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                context.tr('update_ready'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppDimensions.inputBorderRadius),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.orange, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.tr('update_restart_notice'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            AppCardActionButton(
              label: context.tr('install_restart'),
              icon: Icons.system_update,
              isFilled: true,
              onPressed: () => _confirmAndInstall(context, updateService),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppCardActionButton(
              label: context.tr('later'),
              onPressed: () => updateService.reset(),
            ),
          ],
        ),
      ],
    );
  }

  void _confirmAndInstall(BuildContext context, UpdateService updateService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('install_update_title')),
        content: Text(
          context.tr('install_update_message'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              updateService.installUpdate();
            },
            child: Text(context.tr('install_now')),
          ),
        ],
      ),
    );
  }
}

class _InstallingState extends StatelessWidget {
  const _InstallingState();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();

    return Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(settings.accentColor),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          context.tr('installing_update'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final UpdateService updateService;

  const _ErrorState({required this.updateService});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: theme.colorScheme.error.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppDimensions.inputBorderRadius),
            border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: theme.colorScheme.error,
                size: 16,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  updateService.errorMessage ?? context.tr('update_error'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            AppCardActionButton(
              label: context.tr('try_again'),
              icon: Icons.refresh,
              onPressed: () {
                updateService.reset();
                updateService.checkForUpdates(force: true);
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            AppCardActionButton(
              label: context.tr('manual_download'),
              icon: Icons.open_in_new,
              onPressed: () => updateService.openReleasesPage(),
            ),
          ],
        ),
      ],
    );
  }
}

class _VersionInfo extends StatelessWidget {
  final String version;

  const _VersionInfo({required this.version});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Text(
      context.tr('current_version_v', {'version': version}),
      style: theme.textTheme.bodySmall?.copyWith(
        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
      ),
    );
  }
}
