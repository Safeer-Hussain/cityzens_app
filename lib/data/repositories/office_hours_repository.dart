import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/appointment_audit_entry.dart';
import '../models/faculty_member.dart';
import '../models/office_hour_appointment.dart';

class OfficeHoursRepository {
  final AppDatabase database;

  OfficeHoursRepository({required this.database});

  Database get _db => database.db;

  Future<List<FacultyMemberModel>> getFacultyMembers() async {
    final rows = await _db.query('faculty_members', orderBy: 'name ASC');
    return rows.map(FacultyMemberModel.fromMap).toList();
  }

  Future<List<OfficeHourAppointmentModel>> getAppointments({
    String? facultyId,
    String? dateKey,
  }) async {
    final clauses = <String>[];
    final args = <dynamic>[];

    if (facultyId != null && facultyId.isNotEmpty) {
      clauses.add('faculty_id = ?');
      args.add(facultyId);
    }
    if (dateKey != null && dateKey.isNotEmpty) {
      clauses.add('date_key = ?');
      args.add(dateKey);
    }

    final rows = await _db.query(
      'office_hour_appointments',
      where: clauses.isNotEmpty ? clauses.join(' AND ') : null,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'date_key ASC, start_time_minutes ASC',
    );
    return rows.map(OfficeHourAppointmentModel.fromMap).toList();
  }

  Future<List<AppointmentAuditEntryModel>> getAuditTrail({
    String? appointmentId,
  }) async {
    final rows = await _db.query(
      'office_hour_audit_log',
      where: appointmentId != null ? 'appointment_id = ?' : null,
      whereArgs: appointmentId != null ? [appointmentId] : null,
      orderBy: 'timestamp DESC',
    );
    return rows.map(AppointmentAuditEntryModel.fromMap).toList();
  }

  Future<OfficeHourAppointmentModel> bookAppointment(
    OfficeHourAppointmentModel appointment, {
    String reason = 'Initial consultation slot reservation',
  }) async {
    return _db.transaction((txn) async {
      final conflicts = await txn.query(
        'office_hour_appointments',
        where: 'faculty_id = ? AND date_key = ? AND start_time_minutes = ? AND status IN (?, ?)',
        whereArgs: [
          appointment.facultyId,
          appointment.dateKey,
          appointment.startTimeMinutes,
          'scheduled',
          'rescheduled',
        ],
        limit: 1,
      );

      if (conflicts.isNotEmpty) {
        throw StateError(
          'This 15-minute slot is already reserved for ${appointment.facultyName}.',
        );
      }

      await txn.insert(
        'office_hour_appointments',
        appointment.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      final auditEntry = AppointmentAuditEntryModel(
        id: 'aud_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}',
        appointmentId: appointment.id,
        facultyName: appointment.facultyName,
        action: 'created',
        newDateKey: appointment.dateKey,
        newStartMinutes: appointment.startTimeMinutes,
        reason: reason.trim(),
        performedBy: appointment.studentName,
        timestamp: appointment.createdAt,
      );

      await txn.insert('office_hour_audit_log', auditEntry.toMap());
      return appointment;
    });
  }

  Future<OfficeHourAppointmentModel> rescheduleAppointment({
    required String appointmentId,
    required String newDateKey,
    required int newStartTimeMinutes,
    required String reason,
    String performedBy = 'Safeer Hussain',
  }) async {
    return _db.transaction((txn) async {
      final existingRows = await txn.query(
        'office_hour_appointments',
        where: 'id = ?',
        whereArgs: [appointmentId],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw StateError('Appointment record was not found.');
      }

      final existing = OfficeHourAppointmentModel.fromMap(existingRows.first);
      if (existing.isCancelled) {
        throw StateError('Cancelled appointments cannot be rescheduled.');
      }

      final conflicts = await txn.query(
        'office_hour_appointments',
        where: 'faculty_id = ? AND date_key = ? AND start_time_minutes = ? AND id != ? AND status IN (?, ?)',
        whereArgs: [
          existing.facultyId,
          newDateKey,
          newStartTimeMinutes,
          existing.id,
          'scheduled',
          'rescheduled',
        ],
        limit: 1,
      );

      if (conflicts.isNotEmpty) {
        throw StateError(
          'Target 15-minute slot is already booked with ${existing.facultyName}.',
        );
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final duration = existing.durationMinutes > 0
          ? existing.durationMinutes
          : 15;
      final updated = existing.copyWith(
        dateKey: newDateKey,
        startTimeMinutes: newStartTimeMinutes,
        endTimeMinutes: newStartTimeMinutes + duration,
        status: 'rescheduled',
        updatedAt: now,
      );

      await txn.update(
        'office_hour_appointments',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );

      final auditEntry = AppointmentAuditEntryModel(
        id: 'aud_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}',
        appointmentId: existing.id,
        facultyName: existing.facultyName,
        action: 'rescheduled',
        previousDateKey: existing.dateKey,
        previousStartMinutes: existing.startTimeMinutes,
        newDateKey: newDateKey,
        newStartMinutes: newStartTimeMinutes,
        reason: reason.trim(),
        performedBy: performedBy,
        timestamp: now,
      );

      await txn.insert('office_hour_audit_log', auditEntry.toMap());
      return updated;
    });
  }

  Future<OfficeHourAppointmentModel> cancelAppointment({
    required String appointmentId,
    required String reason,
    String performedBy = 'Safeer Hussain',
  }) async {
    return _db.transaction((txn) async {
      final existingRows = await txn.query(
        'office_hour_appointments',
        where: 'id = ?',
        whereArgs: [appointmentId],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw StateError('Appointment record was not found.');
      }

      final existing = OfficeHourAppointmentModel.fromMap(existingRows.first);
      if (existing.isCancelled) {
        return existing;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final updated = existing.copyWith(status: 'cancelled', updatedAt: now);

      await txn.update(
        'office_hour_appointments',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );

      final auditEntry = AppointmentAuditEntryModel(
        id: 'aud_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}',
        appointmentId: existing.id,
        facultyName: existing.facultyName,
        action: 'cancelled',
        previousDateKey: existing.dateKey,
        previousStartMinutes: existing.startTimeMinutes,
        reason: reason.trim(),
        performedBy: performedBy,
        timestamp: now,
      );

      await txn.insert('office_hour_audit_log', auditEntry.toMap());
      return updated;
    });
  }
}
