import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/date_key_utils.dart';

enum VotingWindowMode {
  dayBefore('dayBefore'),
  daysBefore('daysBefore'),
  hoursBefore('hoursBefore'),
  alwaysOpen('alwaysOpen');

  const VotingWindowMode(this.value);
  final String value;

  static VotingWindowMode fromValue(String? raw) {
    return VotingWindowMode.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => VotingWindowMode.dayBefore,
    );
  }
}

class PausedPeriod {
  const PausedPeriod({
    required this.id,
    required this.label,
    required this.startDateKey,
    required this.endDateKey,
  });

  final String id;
  final String label;
  final String startDateKey;
  final String endDateKey;

  bool containsDateKey(String key) {
    return key.compareTo(startDateKey) >= 0 && key.compareTo(endDateKey) <= 0;
  }

  factory PausedPeriod.fromMap(Map<String, dynamic> map) {
    return PausedPeriod(
      id: (map['id'] as String? ?? '').trim(),
      label: (map['label'] as String? ?? '').trim(),
      startDateKey: (map['startDateKey'] as String? ?? '').trim(),
      endDateKey: (map['endDateKey'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label.trim(),
      'startDateKey': startDateKey,
      'endDateKey': endDateKey,
    };
  }
}

class GroupModel {
  const GroupModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.adminId,
    required this.inviteCode,
    required this.memberIds,
    this.notificationHour = 20,
    this.notificationMinute = 0,
    this.timezoneOffsetMinutes = 120,
    this.votingWindowMode = VotingWindowMode.dayBefore,
    this.votingWindowValue = 1,
    this.votingCutoffHour = 23,
    this.votingCutoffMinute = 59,
    this.termName = '',
    this.termStartDateKey,
    this.termEndDateKey,
    this.pausedPeriods = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String adminId;
  final String inviteCode;
  final List<String> memberIds;
  final int notificationHour;
  final int notificationMinute;
  final int timezoneOffsetMinutes;
  final VotingWindowMode votingWindowMode;
  final int votingWindowValue;
  final int votingCutoffHour;
  final int votingCutoffMinute;

  /// Optional semester / term configuration.
  final String termName;
  final String? termStartDateKey;
  final String? termEndDateKey;
  final List<PausedPeriod> pausedPeriods;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool isAdmin(String uid) => adminId == uid;

  String get inviteLink => 'https://zapira-attendance-81.web.app/join/$inviteCode';

  /// Returns the active [PausedPeriod] covering [date], if any.
  PausedPeriod? activePausedPeriodOn(DateTime date) {
    final key = DateKeyUtils.toDateKey(date);
    for (final p in pausedPeriods) {
      if (p.containsDateKey(key)) return p;
    }
    return null;
  }

  /// True when weekly recurring lectures/sections should NOT run on [date]
  /// (either outside term start/end bounds or inside a paused period such as
  /// midterm week or project discussions).
  bool isWeeklyClassesPausedOn(DateTime date) {
    final key = DateKeyUtils.toDateKey(date);
    if (termStartDateKey != null &&
        termStartDateKey!.isNotEmpty &&
        key.compareTo(termStartDateKey!) < 0) {
      return true;
    }
    if (termEndDateKey != null &&
        termEndDateKey!.isNotEmpty &&
        key.compareTo(termEndDateKey!) > 0) {
      return true;
    }
    return activePausedPeriodOn(date) != null;
  }

  factory GroupModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawPaused = data['pausedPeriods'] as List? ?? const [];
    final paused = rawPaused
        .whereType<Map>()
        .map((m) => PausedPeriod.fromMap(Map<String, dynamic>.from(m)))
        .where(
          (p) => p.startDateKey.isNotEmpty && p.endDateKey.isNotEmpty,
        )
        .toList();

    return GroupModel(
      id: doc.id,
      name: (data['name'] as String? ?? '').trim(),
      description: (data['description'] as String? ?? '').trim(),
      adminId: data['adminId'] as String? ?? '',
      inviteCode: data['inviteCode'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] as List? ?? const []),
      notificationHour: (data['notificationHour'] as num?)?.toInt() ?? 20,
      notificationMinute: (data['notificationMinute'] as num?)?.toInt() ?? 0,
      timezoneOffsetMinutes:
          (data['timezoneOffsetMinutes'] as num?)?.toInt() ?? 120,
      votingWindowMode: VotingWindowMode.fromValue(
        data['votingWindowMode'] as String?,
      ),
      votingWindowValue: (data['votingWindowValue'] as num?)?.toInt() ?? 1,
      votingCutoffHour: (data['votingCutoffHour'] as num?)?.toInt() ?? 23,
      votingCutoffMinute: (data['votingCutoffMinute'] as num?)?.toInt() ?? 59,
      termName: (data['termName'] as String? ?? '').trim(),
      termStartDateKey: data['termStartDateKey'] as String?,
      termEndDateKey: data['termEndDateKey'] as String?,
      pausedPeriods: paused,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name.trim(),
      'description': description.trim(),
      'adminId': adminId,
      'inviteCode': inviteCode.trim().toUpperCase(),
      'memberIds': memberIds,
      'notificationHour': notificationHour.clamp(0, 23),
      'notificationMinute': notificationMinute.clamp(0, 59),
      'timezoneOffsetMinutes': timezoneOffsetMinutes.clamp(-720, 840),
      'votingWindowMode': votingWindowMode.value,
      'votingWindowValue': votingWindowValue.clamp(0, 365),
      'votingCutoffHour': votingCutoffHour.clamp(0, 23),
      'votingCutoffMinute': votingCutoffMinute.clamp(0, 59),
      'termName': termName.trim(),
      'termStartDateKey':
          (termStartDateKey?.isNotEmpty ?? false) ? termStartDateKey : null,
      'termEndDateKey':
          (termEndDateKey?.isNotEmpty ?? false) ? termEndDateKey : null,
      'pausedPeriods': pausedPeriods.take(20).map((p) => p.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  GroupModel copyWith({
    String? name,
    String? description,
    String? inviteCode,
    List<String>? memberIds,
    int? notificationHour,
    int? notificationMinute,
    int? timezoneOffsetMinutes,
    VotingWindowMode? votingWindowMode,
    int? votingWindowValue,
    int? votingCutoffHour,
    int? votingCutoffMinute,
    String? termName,
    String? termStartDateKey,
    bool clearTermStart = false,
    String? termEndDateKey,
    bool clearTermEnd = false,
    List<PausedPeriod>? pausedPeriods,
    DateTime? updatedAt,
  }) {
    return GroupModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      adminId: adminId,
      inviteCode: inviteCode ?? this.inviteCode,
      memberIds: memberIds ?? this.memberIds,
      notificationHour: notificationHour ?? this.notificationHour,
      notificationMinute: notificationMinute ?? this.notificationMinute,
      timezoneOffsetMinutes:
          timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
      votingWindowMode: votingWindowMode ?? this.votingWindowMode,
      votingWindowValue: votingWindowValue ?? this.votingWindowValue,
      votingCutoffHour: votingCutoffHour ?? this.votingCutoffHour,
      votingCutoffMinute: votingCutoffMinute ?? this.votingCutoffMinute,
      termName: termName ?? this.termName,
      termStartDateKey:
          clearTermStart ? null : (termStartDateKey ?? this.termStartDateKey),
      termEndDateKey:
          clearTermEnd ? null : (termEndDateKey ?? this.termEndDateKey),
      pausedPeriods: pausedPeriods ?? this.pausedPeriods,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
