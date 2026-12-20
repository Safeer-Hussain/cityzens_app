import 'dart:convert';

import 'faculty_member.dart';

class OfficeHourAppointmentModel {
  final String id;
  final String facultyId;
  final String facultyName;
  final String officeLocation;
  final String studentId;
  final String studentName;
  final String dateKey; // YYYY-MM-DD
  final int startTimeMinutes;
  final int endTimeMinutes;
  final String agendaDescription;
  final List<String> topicTags;
  final String status; // scheduled, rescheduled, cancelled, completed
  final String confirmationCode;
  final int createdAt;
  final int updatedAt;

  const OfficeHourAppointmentModel({
    required this.id,
    required this.facultyId,
    required this.facultyName,
    required this.officeLocation,
    required this.studentId,
    required this.studentName,
    required this.dateKey,
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    required this.agendaDescription,
    required this.topicTags,
    required this.status,
    required this.confirmationCode,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == 'scheduled' || status == 'rescheduled';
  bool get isCancelled => status == 'cancelled';
  bool get isRescheduled => status == 'rescheduled';
  int get durationMinutes => endTimeMinutes - startTimeMinutes;

  String get timeRangeLabel =>
      '${FacultyMemberModel.formatMinutes(startTimeMinutes)} - ${FacultyMemberModel.formatMinutes(endTimeMinutes)}';

  OfficeHourAppointmentModel copyWith({
    String? id,
    String? facultyId,
    String? facultyName,
    String? officeLocation,
    String? studentId,
    String? studentName,
    String? dateKey,
    int? startTimeMinutes,
    int? endTimeMinutes,
    String? agendaDescription,
    List<String>? topicTags,
    String? status,
    String? confirmationCode,
    int? createdAt,
    int? updatedAt,
  }) {
    return OfficeHourAppointmentModel(
      id: id ?? this.id,
      facultyId: facultyId ?? this.facultyId,
      facultyName: facultyName ?? this.facultyName,
      officeLocation: officeLocation ?? this.officeLocation,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      dateKey: dateKey ?? this.dateKey,
      startTimeMinutes: startTimeMinutes ?? this.startTimeMinutes,
      endTimeMinutes: endTimeMinutes ?? this.endTimeMinutes,
      agendaDescription: agendaDescription ?? this.agendaDescription,
      topicTags: topicTags ?? this.topicTags,
      status: status ?? this.status,
      confirmationCode: confirmationCode ?? this.confirmationCode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'faculty_id': facultyId,
      'faculty_name': facultyName,
      'office_location': officeLocation,
      'student_id': studentId,
      'student_name': studentName,
      'date_key': dateKey,
      'start_time_minutes': startTimeMinutes,
      'end_time_minutes': endTimeMinutes,
      'agenda_description': agendaDescription,
      'topic_tags': jsonEncode(topicTags),
      'status': status,
      'confirmation_code': confirmationCode,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory OfficeHourAppointmentModel.fromMap(Map<String, dynamic> map) {
    List<String> parsedTags = const [];
    final rawTags = map['topic_tags'];
    if (rawTags is String && rawTags.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTags);
        if (decoded is List) {
          parsedTags = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        parsedTags = const [];
      }
    } else if (rawTags is List) {
      parsedTags = rawTags.map((e) => e.toString()).toList();
    }

    return OfficeHourAppointmentModel(
      id: map['id'] as String,
      facultyId: map['faculty_id'] as String,
      facultyName: map['faculty_name'] as String,
      officeLocation: map['office_location'] as String,
      studentId: map['student_id'] as String,
      studentName: map['student_name'] as String,
      dateKey: map['date_key'] as String,
      startTimeMinutes: (map['start_time_minutes'] as num?)?.toInt() ?? 540,
      endTimeMinutes: (map['end_time_minutes'] as num?)?.toInt() ?? 555,
      agendaDescription: (map['agenda_description'] as String?) ?? '',
      topicTags: parsedTags,
      status: (map['status'] as String?) ?? 'scheduled',
      confirmationCode: (map['confirmation_code'] as String?) ?? 'OH-0000',
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }
}
