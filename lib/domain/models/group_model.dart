import 'package:cloud_firestore/cloud_firestore.dart';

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
  final DateTime createdAt;
  final DateTime updatedAt;

  bool isAdmin(String uid) => adminId == uid;

  String get inviteLink => 'https://zapira-attendance-81.web.app/join/$inviteCode';

  factory GroupModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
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
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
