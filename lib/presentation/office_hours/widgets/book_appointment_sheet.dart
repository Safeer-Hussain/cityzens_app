import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/faculty_member.dart';
import '../office_hours_provider.dart';

class BookAppointmentSheet extends StatefulWidget {
  final FacultyMemberModel faculty;
  final String initialDateKey;
  final int? initialStartMinutes;

  const BookAppointmentSheet({
    super.key,
    required this.faculty,
    required this.initialDateKey,
    this.initialStartMinutes,
  });

  @override
  State<BookAppointmentSheet> createState() => _BookAppointmentSheetState();
}

class _BookAppointmentSheetState extends State<BookAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _agendaController = TextEditingController();
  final Set<String> _selectedTags = {};
  late String _selectedDateKey;
  int? _selectedStartMinutes;
  String? _tagValidationError;
  String? _slotValidationError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDateKey = widget.initialDateKey;
    _selectedStartMinutes = widget.initialStartMinutes;
  }

  @override
  void dispose() {
    _agendaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provider = context.watch<OfficeHoursProvider>();
    final availableDates = provider.availableDatesForFaculty(widget.faculty);
    final slots = provider.buildSlotsFor(widget.faculty, _selectedDateKey);
    final openSlots = slots.where((s) => !s.isBooked).toList();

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
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.event_available_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '15-MIN CONSULTATION BOOKING',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.primary,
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
                  '${widget.faculty.officeLocation} | ${widget.faculty.officeHoursLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SELECT DATE',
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
                            _shortDateLabel(date),
                            style: TextStyle(
                              fontSize: 11,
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
                              _slotValidationError = null;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'AVAILABLE 15-MINUTE SLOT',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                if (openSlots.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.errorContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.error),
                    ),
                    child: Text(
                      'All 15-minute slots for this date are reserved. Select another day.',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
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
                            _slotValidationError = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                if (_slotValidationError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _slotValidationError!,
                    style: TextStyle(
                      color: colors.error,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _agendaController,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Consultation Agenda',
                    hintText: 'Describe specific questions, lab issues, or research goals...',
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Consultation agenda is required.';
                    }
                    if (value.trim().length < 10) {
                      return 'Enter at least 10 characters describing your agenda.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'ACADEMIC TOPIC TAGS',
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
                  children: OfficeHoursProvider.topicTags.map((tag) {
                    final selected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
                      ),
                      selected: selected,
                      selectedColor: colors.primaryContainer,
                      backgroundColor: colors.surfaceContainer,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (value) {
                        setState(() {
                          if (value) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                          if (_selectedTags.isNotEmpty) {
                            _tagValidationError = null;
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                if (_tagValidationError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _tagValidationError!,
                    style: TextStyle(
                      color: colors.error,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : () => _submit(provider),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    _isSubmitting ? 'Booking Slot...' : 'Confirm Appointment',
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
    final tagsValid = _selectedTags.isNotEmpty;
    final slotValid = _selectedStartMinutes != null;

    setState(() {
      _tagValidationError = tagsValid
          ? null
          : 'Select at least one academic topic tag.';
      _slotValidationError = slotValid
          ? null
          : 'Select an open 15-minute consultation slot.';
    });

    if (!formValid || !tagsValid || !slotValid) return;

    setState(() => _isSubmitting = true);
    final success = await provider.bookAppointment(
      faculty: widget.faculty,
      dateKey: _selectedDateKey,
      startTimeMinutes: _selectedStartMinutes!,
      agendaDescription: _agendaController.text,
      selectedTags: _selectedTags.toList(),
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      final code = provider.lastConfirmedAppointment?.confirmationCode ?? '';
      Navigator.of(context).pop();
      AppFeedback.showSuccess(
        context,
        'Booked ${widget.faculty.name} ($code) in SQLite ledger.',
      );
    } else {
      AppFeedback.showError(
        context,
        provider.errorMessage ?? 'Unable to reserve consultation slot.',
      );
    }
  }

  String _shortDateLabel(DateTime date) {
    const days = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri'};
    const months = {
      1: 'Jan',
      2: 'Feb',
      3: 'Mar',
      4: 'Apr',
      5: 'May',
      6: 'Jun',
      7: 'Jul',
      8: 'Aug',
      9: 'Sep',
      10: 'Oct',
      11: 'Nov',
      12: 'Dec',
    };
    return '${days[date.weekday] ?? ''} ${months[date.month] ?? ''} ${date.day}';
  }
}
