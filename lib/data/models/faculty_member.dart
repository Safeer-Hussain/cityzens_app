import 'dart:convert';

class FacultyMemberModel {
  final String id;
  final String name;
  final String title;
  final String department;
  final String officeLocation;
  final List<String> courseCodes;
  final List<int> availableDays; // 1 = Mon .. 5 = Fri
  final int slotStartMinutes;
  final int slotEndMinutes;
  final int slotDurationMinutes;
  final List<String> specialties;
  final String initials;

  const FacultyMemberModel({
    required this.id,
    required this.name,
    required this.title,
    required this.department,
    required this.officeLocation,
    required this.courseCodes,
    required this.availableDays,
    required this.slotStartMinutes,
    required this.slotEndMinutes,
    this.slotDurationMinutes = 15,
    required this.specialties,
    required this.initials,
  });

  List<int> generateDailySlotStarts() {
    final starts = <int>[];
    final step = slotDurationMinutes <= 0 ? 15 : slotDurationMinutes;
    for (int t = slotStartMinutes; t + step <= slotEndMinutes; t += step) {
      starts.add(t);
    }
    return starts;
  }

  String get officeHoursLabel =>
      '${formatMinutes(slotStartMinutes)} - ${formatMinutes(slotEndMinutes)}';

  String get availableDaysLabel {
    const names = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri'};
    return availableDays.map((d) => names[d] ?? 'Day').join(', ');
  }

  static String formatMinutes(int minutes) {
    final clamped = minutes.clamp(0, 1439);
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  FacultyMemberModel copyWith({
    String? id,
    String? name,
    String? title,
    String? department,
    String? officeLocation,
    List<String>? courseCodes,
    List<int>? availableDays,
    int? slotStartMinutes,
    int? slotEndMinutes,
    int? slotDurationMinutes,
    List<String>? specialties,
    String? initials,
  }) {
    return FacultyMemberModel(
      id: id ?? this.id,
      name: name ?? this.name,
      title: title ?? this.title,
      department: department ?? this.department,
      officeLocation: officeLocation ?? this.officeLocation,
      courseCodes: courseCodes ?? this.courseCodes,
      availableDays: availableDays ?? this.availableDays,
      slotStartMinutes: slotStartMinutes ?? this.slotStartMinutes,
      slotEndMinutes: slotEndMinutes ?? this.slotEndMinutes,
      slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
      specialties: specialties ?? this.specialties,
      initials: initials ?? this.initials,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'title': title,
      'department': department,
      'office_location': officeLocation,
      'course_codes': jsonEncode(courseCodes),
      'available_days': jsonEncode(availableDays),
      'slot_start_minutes': slotStartMinutes,
      'slot_end_minutes': slotEndMinutes,
      'slot_duration_minutes': slotDurationMinutes,
      'specialties': jsonEncode(specialties),
      'initials': initials,
    };
  }

  factory FacultyMemberModel.fromMap(Map<String, dynamic> map) {
    return FacultyMemberModel(
      id: map['id'] as String,
      name: map['name'] as String,
      title: map['title'] as String,
      department: map['department'] as String,
      officeLocation: map['office_location'] as String,
      courseCodes: _decodeStringList(map['course_codes']),
      availableDays: _decodeIntList(map['available_days']),
      slotStartMinutes: (map['slot_start_minutes'] as num?)?.toInt() ?? 540,
      slotEndMinutes: (map['slot_end_minutes'] as num?)?.toInt() ?? 660,
      slotDurationMinutes:
          (map['slot_duration_minutes'] as num?)?.toInt() ?? 15,
      specialties: _decodeStringList(map['specialties']),
      initials: (map['initials'] as String?) ?? 'FM',
    );
  }

  static List<String> _decodeStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        return const [];
      }
    }
    return const [];
  }

  static List<int> _decodeIntList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()) ?? 1)
          .toList();
    }
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .map(
                (e) => e is num ? e.toInt() : int.tryParse(e.toString()) ?? 1,
              )
              .toList();
        }
      } catch (_) {
        return const [];
      }
    }
    return const [];
  }
}
