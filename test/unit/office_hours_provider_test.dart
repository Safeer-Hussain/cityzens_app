import 'package:flutter_test/flutter_test.dart';
import 'package:cityzens_app/data/repositories/office_hours_repository.dart';
import 'package:cityzens_app/presentation/office_hours/office_hours_provider.dart';

import '../helpers/test_database.dart';

void main() {
  group('OfficeHoursProvider & Audit Trail Tests', () {
    late OfficeHoursRepository repository;
    late OfficeHoursProvider provider;

    setUp(() async {
      final db = await createTestDatabase();
      repository = OfficeHoursRepository(database: db);
      provider = OfficeHoursProvider(repository: repository);
    });

    test('Loads seeded faculty directory, 15-minute slots, appointments, and audit trail', () async {
      await provider.loadData();

      expect(provider.facultyMembers.length, equals(3));
      expect(provider.selectedFaculty, isNotNull);
      expect(provider.appointments.length, equals(1));
      expect(provider.auditLog.length, equals(1));

      final slots = provider.slotsForSelection;
      expect(slots.length, equals(8)); // 2 hours / 15-min slots
      for (final slot in slots) {
        expect(slot.durationMinutes, equals(15));
      }
    });

    test('Books an open 15-minute consultation slot and records created audit entry in SQLite', () async {
      await provider.loadData();
      final faculty = provider.selectedFaculty!;
      final openSlot = provider.slotsForSelection.firstWhere(
        (s) => !s.isBooked,
      );

      final success = await provider.bookAppointment(
        faculty: faculty,
        dateKey: provider.selectedDateKey,
        startTimeMinutes: openSlot.startMinutes,
        agendaDescription:
            'Discuss Raft snapshot truncation latency benchmarks.',
        selectedTags: ['Thesis Advising', 'Lab Debugging'],
      );

      expect(success, true);
      expect(provider.appointments.length, equals(2));
      expect(provider.auditLog.length, equals(2));
      expect(
        provider.lastConfirmedAppointment?.confirmationCode,
        startsWith('OH-'),
      );
      expect(
        provider.auditLog.any(
          (e) =>
              e.action == 'created' &&
              e.newStartMinutes == openSlot.startMinutes,
        ),
        true,
      );

      // Attempt to double-book the exact same 15-minute slot
      final collision = await provider.bookAppointment(
        faculty: faculty,
        dateKey: provider.selectedDateKey,
        startTimeMinutes: openSlot.startMinutes,
        agendaDescription: 'Duplicate booking attempt for collision test.',
        selectedTags: ['Exam Review'],
      );

      expect(collision, false);
      expect(provider.errorMessage, contains('already reserved'));
    });

    test(
      'Rejects invalid booking agendas and empty topic tag selections',
      () async {
        await provider.loadData();
        final faculty = provider.selectedFaculty!;
        final openSlot = provider.slotsForSelection.firstWhere(
          (s) => !s.isBooked,
        );

        final shortAgenda = await provider.bookAppointment(
          faculty: faculty,
          dateKey: provider.selectedDateKey,
          startTimeMinutes: openSlot.startMinutes,
          agendaDescription: 'Too short',
          selectedTags: ['Thesis Advising'],
        );
        expect(shortAgenda, false);
        expect(provider.errorMessage, contains('at least 10 characters'));

        final noTags = await provider.bookAppointment(
          faculty: faculty,
          dateKey: provider.selectedDateKey,
          startTimeMinutes: openSlot.startMinutes,
          agendaDescription: 'Valid agenda description for office hours check.',
          selectedTags: const [],
        );
        expect(noTags, false);
        expect(provider.errorMessage, contains('topic tag'));
      },
    );

    test('Reschedules appointment, frees previous slot, and appends rescheduled audit log', () async {
      await provider.loadData();
      final existing = provider.appointments.first;
      final faculty = provider.facultyById(existing.facultyId)!;
      final oldStart = existing.startTimeMinutes;
      final openSlot = provider
          .buildSlotsFor(faculty, existing.dateKey)
          .firstWhere((s) => !s.isBooked);

      final success = await provider.rescheduleAppointment(
        appointmentId: existing.id,
        newDateKey: existing.dateKey,
        newStartTimeMinutes: openSlot.startMinutes,
        reason: 'Conflict with CS-405 profiling lab demonstration',
      );

      expect(success, true);

      final updated = provider.appointments.firstWhere(
        (a) => a.id == existing.id,
      );
      expect(updated.status, equals('rescheduled'));
      expect(updated.startTimeMinutes, equals(openSlot.startMinutes));

      final slotsAfter = provider.buildSlotsFor(faculty, existing.dateKey);
      expect(
        slotsAfter.firstWhere((s) => s.startMinutes == oldStart).isBooked,
        false,
      );
      expect(
        slotsAfter
            .firstWhere((s) => s.startMinutes == openSlot.startMinutes)
            .isBooked,
        true,
      );

      final reschedAudit = provider.auditLog.firstWhere(
        (e) => e.action == 'rescheduled',
      );
      expect(reschedAudit.previousStartMinutes, equals(oldStart));
      expect(reschedAudit.newStartMinutes, equals(openSlot.startMinutes));
      expect(reschedAudit.reason, contains('profiling lab'));
    });

    test('Cancels appointment, frees occupied slot, and persists cancelled audit record', () async {
      await provider.loadData();
      final existing = provider.appointments.first;
      final faculty = provider.facultyById(existing.facultyId)!;

      final cancelled = await provider.cancelAppointment(
        appointmentId: existing.id,
        reason: 'Issue resolved during peer study session',
      );

      expect(cancelled, true);

      final after = provider.appointments.firstWhere(
        (a) => a.id == existing.id,
      );
      expect(after.isCancelled, true);

      final freedSlot = provider
          .buildSlotsFor(faculty, existing.dateKey)
          .firstWhere((s) => s.startMinutes == existing.startTimeMinutes);
      expect(freedSlot.isBooked, false);

      expect(
        provider.auditLog.any(
          (e) =>
              e.action == 'cancelled' &&
              e.reason == 'Issue resolved during peer study session',
        ),
        true,
      );
    });

    test('Filters appointments by topic tag and audit log by action', () async {
      await provider.loadData();
      final existing = provider.appointments.first;

      provider.setTopicFilter('Thesis Advising');
      expect(provider.filteredAppointments.length, equals(1));

      provider.setTopicFilter('Career Guidance');
      expect(provider.filteredAppointments, isEmpty);

      provider.setTopicFilter('All');
      await provider.cancelAppointment(
        appointmentId: existing.id,
        reason: 'Switching to async review',
      );

      provider.setAuditActionFilter('Cancelled');
      expect(provider.filteredAuditLog.length, equals(1));
      expect(provider.filteredAuditLog.first.action, equals('cancelled'));
    });
  });
}
