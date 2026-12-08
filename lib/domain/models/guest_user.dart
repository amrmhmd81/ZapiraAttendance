import 'package:cloud_firestore/cloud_firestore.dart';

class GuestUser {
  const GuestUser({
    required this.uid,
    required this.displayName,
    required this.avatarColor,
    this.fcmTokens = const [],
    this.locale = 'ar',
    this.pendingGroupIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String uid;
  final String displayName;
  final int avatarColor;
  final List<String> fcmTokens;
  final String locale;
  final List<String> pendingGroupIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory GuestUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return GuestUser(
      uid: doc.id,
      displayName: (data['displayName'] as String? ?? '').trim(),
      avatarColor: (data['avatarColor'] as num?)?.toInt().clamp(0, 7) ?? 0,
      fcmTokens: List<String>.from(data['fcmTokens'] as List? ?? const []),
      locale: data['locale'] as String? ?? 'ar',
      pendingGroupIds: List<String>.from(
        data['pendingGroupIds'] as List? ?? const [],
      ),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName.trim(),
      'avatarColor': avatarColor.clamp(0, 7),
      'fcmTokens': fcmTokens.take(10).toList(),
      'locale': locale == 'en' ? 'en' : 'ar',
      'pendingGroupIds': pendingGroupIds.take(20).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  GuestUser copyWith({
    String? displayName,
    int? avatarColor,
    List<String>? fcmTokens,
    String? locale,
    List<String>? pendingGroupIds,
    DateTime? updatedAt,
  }) {
    return GuestUser(
      uid: uid,
      displayName: displayName ?? this.displayName,
      avatarColor: avatarColor ?? this.avatarColor,
      fcmTokens: fcmTokens ?? this.fcmTokens,
      locale: locale ?? this.locale,
      pendingGroupIds: pendingGroupIds ?? this.pendingGroupIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
