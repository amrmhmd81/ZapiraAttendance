import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/date_key_utils.dart';
import 'group_model.dart';

enum SessionType {
  lecture('lecture'),
  section('section'),
  project('project'),
  midterm('midterm'),
  finalExam('finalExam');

  const SessionType(this.value);
  final String value;

  bool get isSpecialEvent =>
      this == SessionType.project ||
      this == SessionType.midterm ||
      this == SessionType.finalExam;

  static SessionType fromValue(String? raw) {
    return SessionType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SessionType.lecture,
    );
  }
}

class ClassSession {
  const ClassSession({
    required this.id,
    required this.title,
    required this.type,
    this.location = '',
    required this.isRecurring,
    this.weekday,
    this.dateKey,
    this.startDateKey,
    this.endDateKey,
    this.excludedDates = const [],
    required this.startMinutes,
    required this.endMinutes,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String title;
  final SessionType type;
  final String location;
  final bool isRecurring;

  /// ISO weekday: 1 = Monday .. 7 = Sunday (used when [isRecurring] is true).
  final int? weekday;

  /// Specific YYYY-MM-DD date (used when [isRecurring] is false).
  final String? dateKey;
  final String? startDateKey;
  final String? endDateKey;
  final List<String> excludedDates;

  /// Minutes since midnight (0..1439).
  final int startMinutes;

  /// Minutes since midnight (1..1440).
  final int endMinutes;
  final String createdBy;
  final DateTime createdAt;

  /// Checks whether this session takes place on [date].
  /// When [group] is supplied, recurring weekly sessions automatically respect
  /// the group's semester start/end dates and paused periods (e.g., midterm
  /// week or project discussions), while one-time dated events still run.
  bool occursOnDate(DateTime date, {GroupModel? group}) {
    final key = DateKeyUtils.toDateKey(date);
    if (excludedDates.contains(key)) return false;

    if (!isRecurring) {
      return dateKey == key;
    }

    if (group != null && group.isWeeklyClassesPausedOn(date)) {
      return false;
    }
    if (weekday != date.weekday) return false;
    if (startDateKey != null && key.compareTo(startDateKey!) < 0) return false;
    if (endDateKey != null && key.compareTo(endDateKey!) > 0) return false;
    return true;
  }

  factory ClassSession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return ClassSession(
      id: doc.id,
      title: (data['title'] as String? ?? '').trim(),
      type: SessionType.fromValue(data['type'] as String?),
      location: (data['location'] as String? ?? '').trim(),
      isRecurring: data['isRecurring'] as bool? ?? false,
      weekday: (data['weekday'] as num?)?.toInt(),
      dateKey: data['dateKey'] as String?,
      startDateKey: data['startDateKey'] as String?,
      endDateKey: data['endDateKey'] as String?,
      excludedDates: List<String>.from(
        data['excludedDates'] as List? ?? const [],
      ),
      startMinutes: (data['startMinutes'] as num?)?.toInt() ?? 540,
      endMinutes: (data['endMinutes'] as num?)?.toInt() ?? 660,
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title.trim(),
      'type': type.value,
      'location': location.trim(),
      'isRecurring': isRecurring,
      'weekday': isRecurring ? weekday : null,
      'dateKey': isRecurring ? null : dateKey,
      'startDateKey': isRecurring ? startDateKey : null,
      'endDateKey': isRecurring ? endDateKey : null,
      'excludedDates': excludedDates.take(100).toList(),
      'startMinutes': startMinutes.clamp(0, 1439),
      'endMinutes': endMinutes.clamp(1, 1440),
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  ClassSession copyWith({
    String? title,
    SessionType? type,
    String? location,
    bool? isRecurring,
    int? weekday,
    String? dateKey,
    String? startDateKey,
    String? endDateKey,
    List<String>? excludedDates,
    int? startMinutes,
    int? endMinutes,
  }) {
    return ClassSession(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      location: location ?? this.location,
      isRecurring: isRecurring ?? this.isRecurring,
      weekday: weekday ?? this.weekday,
      dateKey: dateKey ?? this.dateKey,
      startDateKey: startDateKey ?? this.startDateKey,
      endDateKey: endDateKey ?? this.endDateKey,
      excludedDates: excludedDates ?? this.excludedDates,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }
}
