import 'faculty_member.dart';

class AppointmentAuditEntryModel {
  final String id;
  final String appointmentId;
  final String facultyName;
  final String action; // created, rescheduled, cancelled
  final String? previousDateKey;
  final int? previousStartMinutes;
  final String? newDateKey;
  final int? newStartMinutes;
  final String reason;
  final String performedBy;
  final int timestamp;

  const AppointmentAuditEntryModel({
    required this.id,
    required this.appointmentId,
    required this.facultyName,
    required this.action,
    this.previousDateKey,
    this.previousStartMinutes,
    this.newDateKey,
    this.newStartMinutes,
    required this.reason,
    required this.performedBy,
    required this.timestamp,
  });

  String get transitionSummary {
    if (action == 'rescheduled' &&
        previousDateKey != null &&
        previousStartMinutes != null &&
        newDateKey != null &&
        newStartMinutes != null) {
      return '$previousDateKey ${FacultyMemberModel.formatMinutes(previousStartMinutes!)} -> '
          '$newDateKey ${FacultyMemberModel.formatMinutes(newStartMinutes!)}';
    }
    if (action == 'cancelled' &&
        previousDateKey != null &&
        previousStartMinutes != null) {
      return 'Released $previousDateKey ${FacultyMemberModel.formatMinutes(previousStartMinutes!)}';
    }
    if (newDateKey != null && newStartMinutes != null) {
      return 'Booked $newDateKey ${FacultyMemberModel.formatMinutes(newStartMinutes!)}';
    }
    return 'Updated appointment record';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'appointment_id': appointmentId,
      'faculty_name': facultyName,
      'action': action,
      'previous_date_key': previousDateKey,
      'previous_start_minutes': previousStartMinutes,
      'new_date_key': newDateKey,
      'new_start_minutes': newStartMinutes,
      'reason': reason,
      'performed_by': performedBy,
      'timestamp': timestamp,
    };
  }

  factory AppointmentAuditEntryModel.fromMap(Map<String, dynamic> map) {
    return AppointmentAuditEntryModel(
      id: map['id'] as String,
      appointmentId: map['appointment_id'] as String,
      facultyName: (map['faculty_name'] as String?) ?? 'Faculty Member',
      action: (map['action'] as String?) ?? 'created',
      previousDateKey: map['previous_date_key'] as String?,
      previousStartMinutes: (map['previous_start_minutes'] as num?)?.toInt(),
      newDateKey: map['new_date_key'] as String?,
      newStartMinutes: (map['new_start_minutes'] as num?)?.toInt(),
      reason: (map['reason'] as String?) ?? '',
      performedBy: (map['performed_by'] as String?) ?? 'Safeer Hussain',
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
    );
  }
}
