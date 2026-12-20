import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/faculty_member.dart';
import '../../../data/models/office_hour_appointment.dart';
import '../office_hours_provider.dart';

class RescheduleAppointmentSheet extends StatefulWidget {
  final OfficeHourAppointmentModel appointment;
  final FacultyMemberModel faculty;

  const RescheduleAppointmentSheet({
    super.key,
    required this.appointment,
    required this.faculty,
  });

  @override
  State<RescheduleAppointmentSheet> createState() =>
      _RescheduleAppointmentSheetState();
}

class _RescheduleAppointmentSheetState
    extends State<RescheduleAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  late String _selectedDateKey;
  int? _selectedStartMinutes;
  String? _slotError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDateKey = widget.appointment.dateKey;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provider = context.watch<OfficeHoursProvider>();
    final availableDates = provider.availableDatesForFaculty(widget.faculty);
    final openSlots = provider
        .buildSlotsFor(
          widget.faculty,
          _selectedDateKey,
          excludeAppointmentId: widget.appointment.id,
        )
        .where(
          (slot) =>
              !slot.isBooked &&
              !(_selectedDateKey == widget.appointment.dateKey &&
                  slot.startMinutes == widget.appointment.startTimeMinutes),
        )
        .toList();

    if (_selectedStartMinutes == null ||
        !openSlots.any((s) => s.startMinutes == _selectedStartMinutes)) {
      _selectedStartMinutes = openSlots.isNotEmpty
          ? openSlots.first.startMinutes
          : null;
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          top: 16,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.update_rounded,
                        color: colors.onTertiaryContainer,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RESCHEDULE AUDIT ENTRY',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.tertiary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          Text(
                            widget.faculty.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: colors.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Current: ${widget.appointment.dateKey} | ${widget.appointment.timeRangeLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'NEW DATE',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: availableDates.map((date) {
                      final key = FacultyMemberModel.formatDateKey(date);
                      final isSelected = key == _selectedDateKey;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            key,
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? colors.onPrimary
                                  : colors.onSurface,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: colors.primary,
                          backgroundColor: colors.surfaceContainer,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) {
                            setState(() {
                              _selectedDateKey = key;
                              _selectedStartMinutes = null;
                              _slotError = null;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'NEW 15-MINUTE SLOT',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: openSlots.map((slot) {
                    final isSelected =
                        _selectedStartMinutes == slot.startMinutes;
                    return ChoiceChip(
                      label: Text(
                        slot.rangeLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? colors.onSecondary
                              : colors.onSurface,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: colors.secondary,
                      backgroundColor: colors.surfaceContainer,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setState(() {
                          _selectedStartMinutes = slot.startMinutes;
                          _slotError = null;
                        });
                      },
                    );
                  }).toList(),
                ),
                if (_slotError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _slotError!,
                    style: TextStyle(color: colors.error, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _reasonController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Reschedule Reason (Logged in Audit Trail)',
                    hintText: 'e.g. Lab session extended by 30 minutes',
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().length < 5) {
                      return 'Provide a reason of at least 5 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : () => _submit(provider),
                  icon: const Icon(Icons.update_rounded, size: 18),
                  label: Text(
                    _isSubmitting ? 'Saving...' : 'Confirm Reschedule',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(OfficeHoursProvider provider) async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final slotValid = _selectedStartMinutes != null;
    setState(() {
      _slotError = slotValid
          ? null
          : 'Select an available replacement 15-minute slot.';
    });
    if (!formValid || !slotValid) return;

    setState(() => _isSubmitting = true);
    final success = await provider.rescheduleAppointment(
      appointmentId: widget.appointment.id,
      newDateKey: _selectedDateKey,
      newStartTimeMinutes: _selectedStartMinutes!,
      reason: _reasonController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.of(context).pop();
      AppFeedback.showSuccess(
        context,
        'Appointment rescheduled and logged in SQLite audit trail.',
      );
    } else {
      AppFeedback.showError(
        context,
        provider.errorMessage ?? 'Unable to reschedule appointment.',
      );
    }
  }
}
