import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/models/appointment_audit_entry.dart';
import '../../data/models/faculty_member.dart';
import '../../data/models/office_hour_appointment.dart';
import '../../data/repositories/office_hours_repository.dart';

class OfficeHourSlot {
  final int startMinutes;
  final int endMinutes;
  final OfficeHourAppointmentModel? existingAppointment;

  const OfficeHourSlot({
    required this.startMinutes,
    required this.endMinutes,
    this.existingAppointment,
  });

  bool get isBooked => existingAppointment != null;
  int get durationMinutes => endMinutes - startMinutes;

  String get startLabel => FacultyMemberModel.formatMinutes(startMinutes);
  String get rangeLabel =>
      '${FacultyMemberModel.formatMinutes(startMinutes)} - ${FacultyMemberModel.formatMinutes(endMinutes)}';
}

class OfficeHoursProvider extends ChangeNotifier {
  final OfficeHoursRepository repository;

  final String studentId = 'CTZ-2026-8842';
  final String studentName = 'Safeer Hussain';

  static const List<String> topicTags = [
    'Thesis Advising',
    'Lab Debugging',
    'Exam Review',
    'Grading Appeal',
    'Research Collaboration',
    'Career Guidance',
  ];

  bool _isLoading = false;
  String? _errorMessage;

  List<FacultyMemberModel> _facultyMembers = [];
  List<OfficeHourAppointmentModel> _appointments = [];
  List<AppointmentAuditEntryModel> _auditLog = [];

  FacultyMemberModel? _selectedFaculty;
  late DateTime _selectedDate;
  int _activeTab = 0; // 0: Schedule, 1: Appointments, 2: Audit Trail
  String _topicFilter = 'All';
  String _auditActionFilter = 'All';
  String _searchQuery = '';

  OfficeHourAppointmentModel? _lastConfirmedAppointment;

  OfficeHoursProvider({required this.repository}) {
    final now = DateTime.now();
    var firstWeekday = DateTime(now.year, now.month, now.day);
    while (firstWeekday.weekday > 5) {
      firstWeekday = firstWeekday.add(const Duration(days: 1));
    }
    _selectedDate = firstWeekday;
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<FacultyMemberModel> get facultyMembers =>
      List.unmodifiable(_facultyMembers);
  List<OfficeHourAppointmentModel> get appointments =>
      List.unmodifiable(_appointments);
  List<AppointmentAuditEntryModel> get auditLog => List.unmodifiable(_auditLog);

  FacultyMemberModel? get selectedFaculty => _selectedFaculty;
  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => FacultyMemberModel.formatDateKey(_selectedDate);
  int get activeTab => _activeTab;
  String get topicFilter => _topicFilter;
  String get auditActionFilter => _auditActionFilter;
  String get searchQuery => _searchQuery;
  OfficeHourAppointmentModel? get lastConfirmedAppointment =>
      _lastConfirmedAppointment;

  List<DateTime> get upcomingWeekdays {
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    final result = <DateTime>[];
    while (result.length < 10) {
      if (cursor.weekday <= 5) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  List<DateTime> availableDatesForFaculty(FacultyMemberModel faculty) {
    return upcomingWeekdays
        .where((d) => faculty.availableDays.contains(d.weekday))
        .toList();
  }

  List<OfficeHourSlot> get slotsForSelection {
    final faculty = _selectedFaculty;
    if (faculty == null) return const [];
    return buildSlotsFor(faculty, selectedDateKey);
  }

  List<OfficeHourSlot> buildSlotsFor(
    FacultyMemberModel faculty,
    String dateKey, {
    String? excludeAppointmentId,
  }) {
    final starts = faculty.generateDailySlotStarts();
    final step = faculty.slotDurationMinutes <= 0
        ? 15
        : faculty.slotDurationMinutes;
    return starts.map((start) {
      OfficeHourAppointmentModel? match;
      for (final apt in _appointments) {
        if (apt.facultyId == faculty.id &&
            apt.dateKey == dateKey &&
            apt.startTimeMinutes == start &&
            apt.isActive &&
            apt.id != excludeAppointmentId) {
          match = apt;
          break;
        }
      }
      return OfficeHourSlot(
        startMinutes: start,
        endMinutes: start + step,
        existingAppointment: match,
      );
    }).toList();
  }

  List<OfficeHourAppointmentModel> get activeAppointments =>
      _appointments.where((a) => a.isActive).toList();

  List<OfficeHourAppointmentModel> get cancelledAppointments =>
      _appointments.where((a) => a.isCancelled).toList();

  List<FacultyMemberModel> get filteredFaculty {
    if (_searchQuery.trim().isEmpty) return _facultyMembers;
    final q = _searchQuery.trim().toLowerCase();
    return _facultyMembers.where((f) {
      return f.name.toLowerCase().contains(q) ||
          f.department.toLowerCase().contains(q) ||
          f.officeLocation.toLowerCase().contains(q) ||
          f.courseCodes.any((c) => c.toLowerCase().contains(q)) ||
          f.specialties.any((s) => s.toLowerCase().contains(q));
    }).toList();
  }

  List<OfficeHourAppointmentModel> get filteredAppointments {
    return _appointments.where((apt) {
      if (_topicFilter != 'All' && !apt.topicTags.contains(_topicFilter)) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return apt.facultyName.toLowerCase().contains(q) ||
            apt.agendaDescription.toLowerCase().contains(q) ||
            apt.confirmationCode.toLowerCase().contains(q) ||
            apt.topicTags.any((t) => t.toLowerCase().contains(q));
      }
      return true;
    }).toList();
  }

  List<AppointmentAuditEntryModel> get filteredAuditLog {
    return _auditLog.where((entry) {
      if (_auditActionFilter != 'All' &&
          entry.action.toLowerCase() != _auditActionFilter.toLowerCase()) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return entry.facultyName.toLowerCase().contains(q) ||
            entry.reason.toLowerCase().contains(q) ||
            entry.action.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _facultyMembers = await repository.getFacultyMembers();
      _appointments = await repository.getAppointments();
      _auditLog = await repository.getAuditTrail();

      if (_facultyMembers.isNotEmpty) {
        final prevId = _selectedFaculty?.id;
        _selectedFaculty = prevId != null
            ? _facultyMembers.firstWhere(
                (f) => f.id == prevId,
                orElse: () => _facultyMembers.first,
              )
            : _facultyMembers.first;
        _ensureValidDateForSelectedFaculty();
      }
    } catch (e) {
      _errorMessage = 'Failed to load office hours ledger: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _ensureValidDateForSelectedFaculty() {
    final faculty = _selectedFaculty;
    if (faculty == null) return;
    final available = availableDatesForFaculty(faculty);
    if (available.isNotEmpty &&
        !available.any(
          (d) => FacultyMemberModel.formatDateKey(d) == selectedDateKey,
        )) {
      _selectedDate = available.first;
    }
  }

  void selectFaculty(FacultyMemberModel faculty) {
    _selectedFaculty = faculty;
    _ensureValidDateForSelectedFaculty();
    notifyListeners();
  }

  void selectDate(DateTime date) {
    _selectedDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  void setActiveTab(int tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    notifyListeners();
  }

  void setTopicFilter(String tag) {
    if (_topicFilter == tag) return;
    _topicFilter = tag;
    notifyListeners();
  }

  void setAuditActionFilter(String action) {
    if (_auditActionFilter == action) return;
    _auditActionFilter = action;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  FacultyMemberModel? facultyById(String id) {
    for (final f in _facultyMembers) {
      if (f.id == id) return f;
    }
    return null;
  }

  Future<bool> bookAppointment({
    required FacultyMemberModel faculty,
    required String dateKey,
    required int startTimeMinutes,
    required String agendaDescription,
    required List<String> selectedTags,
  }) async {
    final cleanAgenda = agendaDescription.trim();
    if (cleanAgenda.length < 10) {
      _errorMessage = 'Agenda description must be at least 10 characters long.';
      notifyListeners();
      return false;
    }
    if (selectedTags.isEmpty) {
      _errorMessage = 'Select at least one academic topic tag.';
      notifyListeners();
      return false;
    }

    try {
      final now = DateTime.now();
      final duration = faculty.slotDurationMinutes <= 0
          ? 15
          : faculty.slotDurationMinutes;
      final coursePrefix = faculty.courseCodes.isNotEmpty
          ? faculty.courseCodes.first.replaceAll(RegExp(r'[^0-9]'), '')
          : '000';
      final suffix = (1000 + Random().nextInt(8999)).toRadixString(16);
      final confirmationCode =
          'OH-${coursePrefix.isEmpty ? "000" : coursePrefix}-${suffix.toUpperCase()}';

      final appointment = OfficeHourAppointmentModel(
        id: 'apt_oh_${now.microsecondsSinceEpoch}_${Random().nextInt(999)}',
        facultyId: faculty.id,
        facultyName: faculty.name,
        officeLocation: faculty.officeLocation,
        studentId: studentId,
        studentName: studentName,
        dateKey: dateKey,
        startTimeMinutes: startTimeMinutes,
        endTimeMinutes: startTimeMinutes + duration,
        agendaDescription: cleanAgenda,
        topicTags: List<String>.from(selectedTags),
        status: 'scheduled',
        confirmationCode: confirmationCode,
        createdAt: now.millisecondsSinceEpoch,
        updatedAt: now.millisecondsSinceEpoch,
      );

      final saved = await repository.bookAppointment(
        appointment,
        reason: 'Topics: ${selectedTags.join(", ")}',
      );
      _lastConfirmedAppointment = saved;
      _errorMessage = null;
      _appointments = await repository.getAppointments();
      _auditLog = await repository.getAuditTrail();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> rescheduleAppointment({
    required String appointmentId,
    required String newDateKey,
    required int newStartTimeMinutes,
    required String reason,
  }) async {
    final cleanReason = reason.trim();
    if (cleanReason.length < 5) {
      _errorMessage = 'Provide a reschedule reason (minimum 5 characters).';
      notifyListeners();
      return false;
    }

    try {
      await repository.rescheduleAppointment(
        appointmentId: appointmentId,
        newDateKey: newDateKey,
        newStartTimeMinutes: newStartTimeMinutes,
        reason: cleanReason,
        performedBy: studentName,
      );
      _errorMessage = null;
      _appointments = await repository.getAppointments();
      _auditLog = await repository.getAuditTrail();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {
    final cleanReason = reason.trim();
    if (cleanReason.length < 5) {
      _errorMessage = 'Provide a cancellation reason (minimum 5 characters).';
      notifyListeners();
      return false;
    }

    try {
      await repository.cancelAppointment(
        appointmentId: appointmentId,
        reason: cleanReason,
        performedBy: studentName,
      );
      _errorMessage = null;
      _appointments = await repository.getAppointments();
      _auditLog = await repository.getAuditTrail();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
      return false;
    }
  }
}
