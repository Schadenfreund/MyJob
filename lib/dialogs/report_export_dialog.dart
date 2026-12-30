import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../utils/app_date_utils.dart';

/// Options chosen before exporting the application report.
class ReportExportOptions {
  const ReportExportOptions({this.lastAppointment});

  /// Adds a row counting the applications sent since this day, if set.
  final DateTime? lastAppointment;
}

/// Asks for the optional report settings. Pops with [ReportExportOptions], or
/// null when cancelled.
class ReportExportDialog extends StatefulWidget {
  const ReportExportDialog({super.key, this.initialAppointment});

  final DateTime? initialAppointment;

  @override
  State<ReportExportDialog> createState() => _ReportExportDialogState();
}

class _ReportExportDialogState extends State<ReportExportDialog> {
  late DateTime? _lastAppointment = widget.initialAppointment;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _lastAppointment;
    final date = await showDatePicker(
      context: context,
      initialDate: initial == null || initial.isAfter(now) ? now : initial,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date != null && mounted) setState(() => _lastAppointment = date);
  }

  @override
  Widget build(BuildContext context) {
    final date = _lastAppointment;

    return AlertDialog(
      title: Text(context.tr('export_report')),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('report_last_appointment_desc')),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(context.tr('report_last_appointment')),
              subtitle: Text(date == null
                  ? context.tr('not_set')
                  : AppDateUtils.formatNumeric(date)),
              trailing: date == null
                  ? const Icon(Icons.edit, size: 18)
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: context.tr('report_remove_date'),
                      onPressed: () => setState(() => _lastAppointment = null),
                    ),
              onTap: _pickDate,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel')),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(
              context, ReportExportOptions(lastAppointment: date)),
          child: Text(context.tr('export')),
        ),
      ],
    );
  }
}
