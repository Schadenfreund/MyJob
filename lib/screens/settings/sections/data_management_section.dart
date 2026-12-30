import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../../exceptions/backup_exceptions.dart';
import '../../../localization/app_localizations.dart';
import '../../../services/auto_backup_service.dart';
import '../../../services/backup_service.dart';
import '../../../services/settings_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_date_utils.dart';
import '../../../utils/dialog_utils.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_card.dart';
import '../widgets/settings_widgets.dart';

/// Backup folder, manual and automatic backups, and restore.
class DataManagementSection extends StatelessWidget {
  const DataManagementSection({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<AppLocalizations>();
    final settings = context.watch<SettingsService>();
    final backupPath = settings.backupPath;
    final autoBackup = settings.autoBackupEnabled && backupPath != null;

    return SectionCard(
      cardId: 'settings_data_management',
      title: loc.tr('data_management'),
      icon: Icons.storage_outlined,
      collapsedPreview:
          _BackupSummary(backupPath: backupPath, autoBackup: autoBackup),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsRow(
            icon: Icons.folder_outlined,
            title: loc.tr('backup_destination'),
            description: backupPath ?? loc.tr('no_backup_location'),
            control: AppCardActionButton(
              onPressed: () => _pickBackupPath(context),
              icon: Icons.folder_open,
              label: loc.tr('select'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCardActionButton(
            onPressed: backupPath == null
                ? null
                : () => _createBackup(context, backupPath),
            icon: Icons.archive_outlined,
            label: loc.tr('create_backup_zip'),
            isFilled: true,
            isFullWidth: true,
          ),
          const SizedBox(height: AppSpacing.xl),
          SettingsRow(
            icon: Icons.history,
            title: loc.tr('auto_backup'),
            description: loc.tr('auto_backup_desc'),
            control: Switch(
              value: autoBackup,
              onChanged: (enable) => _toggleAutoBackup(context, enable),
            ),
          ),
          if (autoBackup) const _AutoBackupOptions(),
          const SizedBox(height: AppSpacing.xl),
          SettingsRow(
            icon: Icons.settings_backup_restore,
            title: loc.tr('restore_backup'),
            description: loc.tr('restore_backup_desc'),
            control: AppCardActionButton(
              onPressed: () => _restore(context),
              icon: Icons.unarchive_outlined,
              label: loc.tr('restore_zip'),
            ),
          ),
        ],
      ),
    );
  }

  /// Let the user choose the backup folder. Returns whether one is set.
  Future<bool> _pickBackupPath(BuildContext context) async {
    final settings = context.read<SettingsService>();
    final path = await FilePicker.platform.getDirectoryPath(
      dialogTitle: context.tr('select_backup_destination'),
      initialDirectory: settings.backupPath,
    );
    if (path != null) await settings.setBackupPath(path);
    return settings.backupPath != null;
  }

  Future<void> _toggleAutoBackup(BuildContext context, bool enable) async {
    final settings = context.read<SettingsService>();
    if (enable &&
        settings.backupPath == null &&
        !await _pickBackupPath(context)) {
      return;
    }
    await settings.setAutoBackup(enabled: enable);
  }

  Future<void> _createBackup(BuildContext context, String destination) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('backup_in_progress')),
        content: Text(context.tr('backup_warning_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('continue')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await _runWithLoading(
      context,
      messageKey: 'creating_backup_please_wait',
      errorKey: 'error_generic',
      action: () => BackupService.instance.createBackup(destination),
      onDone: (file) {
        if (file == null) {
          context.showErrorSnackBar(context.tr('backup_failed'));
        } else {
          context.showSuccessSnackBar(context
              .tr('backup_created', {'filename': p.basename(file.path)}));
        }
      },
    );
  }

  Future<void> _restore(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      dialogTitle: context.tr('select_backup_zip'),
    );
    final zipPath = result?.files.single.path;
    if (zipPath == null || !context.mounted) return;

    final confirmed = await DialogUtils.showDeleteConfirmation(
      context,
      title: context.tr('restore_confirm_title'),
      message: context.tr('restore_confirm_message'),
      confirmLabel: context.tr('restore_confirm_button'),
      icon: Icons.settings_backup_restore,
    );
    if (!confirmed || !context.mounted) return;

    await _runWithLoading(
      context,
      messageKey: 'restoring_backup',
      errorKey: 'error_restore',
      action: () => BackupService.instance.restoreBackup(zipPath),
      onDone: (success) {
        if (success) {
          _showRestartDialog(context);
        } else {
          context.showErrorSnackBar(context.tr('restore_failed'));
        }
      },
    );
  }

  void _showRestartDialog(BuildContext context) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(context.tr('restore_successful_title')),
          content: Text(context.tr('restore_successful_message')),
          actions: [
            FilledButton(
              onPressed: () => exit(0),
              child: Text(context.tr('close_application')),
            ),
          ],
        ),
      );

  /// Run [action] behind a loading dialog. Failures are shown to the user:
  /// backup errors with their own message, others wrapped in [errorKey].
  Future<void> _runWithLoading<T>(
    BuildContext context, {
    required String messageKey,
    required String errorKey,
    required Future<T> Function() action,
    required void Function(T result) onDone,
  }) async {
    final closeLoading =
        DialogUtils.showLoading(context, message: context.tr(messageKey));
    try {
      final result = await action();
      if (!context.mounted) return;
      closeLoading();
      onDone(result);
    } catch (e) {
      if (!context.mounted) return;
      closeLoading();
      context.showErrorSnackBar(e is BackupException
          ? e.toString()
          : context.tr(errorKey, {'error': e.toString()}));
    }
  }
}

String _autoBackupStatus(
    BuildContext context, AppLocalizations loc, AutoBackupService backup) {
  if (backup.isRunning) return loc.tr('auto_backup_running');
  if (backup.error case final error?) {
    return loc.tr('auto_backup_failed', {'error': error});
  }
  if (backup.lastBackup case final last?) {
    final time = TimeOfDay.fromDateTime(last).format(context);
    return loc.tr('auto_backup_last',
        {'date': '${AppDateUtils.formatNumeric(last)} $time'});
  }
  return loc.tr('auto_backup_none');
}

/// Backup folder and state of the automatic backup for the collapsed card.
class _BackupSummary extends StatelessWidget {
  const _BackupSummary({required this.backupPath, required this.autoBackup});

  final String? backupPath;
  final bool autoBackup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final loc = context.watch<AppLocalizations>();
    final backup = context.watch<AutoBackupService>();
    final failed = autoBackup && backup.error != null && !backup.isRunning;

    return AppChipSummary(chips: [
      AppChip(
        icon: Icons.folder_outlined,
        label: backupPath ?? loc.tr('no_backup_location'),
        color: backupPath == null ? muted : null,
      ),
      AppChip(
        icon: failed ? Icons.error_outline : Icons.history,
        label: autoBackup
            ? _autoBackupStatus(context, loc, backup)
            : loc.tr('auto_backup_off'),
        color: failed ? theme.colorScheme.error : (autoBackup ? null : muted),
      ),
    ]);
  }
}

/// Frequency, number of versions and status of the automatic backup.
class _AutoBackupOptions extends StatelessWidget {
  const _AutoBackupOptions();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = context.watch<AppLocalizations>();
    final settings = context.watch<SettingsService>();
    final backup = context.watch<AutoBackupService>();
    final failed = backup.error != null && !backup.isRunning;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xl,
            children: [
              _LabeledDropdown(
                label: loc.tr('auto_backup_interval'),
                value: settings.autoBackupIntervalDays,
                options: {
                  1: loc.tr('auto_backup_daily'),
                  7: loc.tr('auto_backup_weekly'),
                },
                onChanged: (days) => settings.setAutoBackup(intervalDays: days),
              ),
              _LabeledDropdown(
                label: loc.tr('auto_backup_keep'),
                value: settings.autoBackupKeepCount,
                options: const {5: '5', 10: '10', 20: '20', 50: '50'},
                onChanged: (count) => settings.setAutoBackup(keepCount: count),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _autoBackupStatus(context, loc, backup),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: failed ? theme.colorScheme.error : null),
          ),
        ],
      ),
    );
  }
}

class _LabeledDropdown extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final int value;
  final Map<int, String> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(width: AppSpacing.sm),
          DropdownButton<int>(
            value: value,
            items: [
              // Keep a value that was edited into settings.json by hand
              for (final option in {...options.keys, value})
                DropdownMenuItem(
                    value: option, child: Text(options[option] ?? '$option')),
            ],
            onChanged: (selected) {
              if (selected != null) onChanged(selected);
            },
          ),
        ],
      );
}
