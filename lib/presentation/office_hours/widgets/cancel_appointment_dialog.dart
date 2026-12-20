import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/office_hour_appointment.dart';
import '../office_hours_provider.dart';

class CancelAppointmentDialog extends StatefulWidget {
  final OfficeHourAppointmentModel appointment;

  const CancelAppointmentDialog({super.key, required this.appointment});

  @override
  State<CancelAppointmentDialog> createState() =>
      _CancelAppointmentDialogState();
}

class _CancelAppointmentDialogState extends State<CancelAppointmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provider = context.read<OfficeHoursProvider>();

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(Icons.event_busy_rounded, color: colors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Cancel Appointment',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.appointment.facultyName} | ${widget.appointment.dateKey} (${widget.appointment.timeRangeLabel})',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Cancellation Reason',
                  hintText: 'Recorded permanently in SQLite audit trail...',
                  filled: true,
                  fillColor: colors.surfaceContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 5) {
                    return 'Provide a reason (minimum 5 characters).';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(
            'Keep Slot',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: _isSubmitting
              ? null
              : () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  setState(() => _isSubmitting = true);
                  final success = await provider.cancelAppointment(
                    appointmentId: widget.appointment.id,
                    reason: _reasonController.text,
                  );
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.of(context).pop();
                    AppFeedback.showWarning(
                      context,
                      'Appointment cancelled and recorded in audit trail.',
                    );
                  } else {
                    setState(() => _isSubmitting = false);
                    AppFeedback.showError(
                      context,
                      provider.errorMessage ?? 'Unable to cancel appointment.',
                    );
                  }
                },
          child: const Text('Confirm Cancel'),
        ),
      ],
    );
  }
}
