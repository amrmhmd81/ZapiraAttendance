import 'package:cloud_firestore/cloud_firestore.dart';

enum MemberRole {
  admin('admin'),
  member('member');

  const MemberRole(this.value);
  final String value;

  static MemberRole fromValue(String? raw) {
    return raw == 'admin' ? MemberRole.admin : MemberRole.member;
  }
}

class GroupMember {
  const GroupMember({
    required this.uid,
    required this.displayName,
    required this.avatarColor,
    required this.role,
    required this.joinedAt,
  });

  final String uid;
  final String displayName;
  final int avatarColor;
  final MemberRole role;
  final DateTime joinedAt;

  bool get isAdmin => role == MemberRole.admin;

  factory GroupMember.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return GroupMember(
      uid: doc.id,
      displayName: (data['displayName'] as String? ?? '').trim(),
      avatarColor: (data['avatarColor'] as num?)?.toInt().clamp(0, 7) ?? 0,
      role: MemberRole.fromValue(data['role'] as String?),
      joinedAt: data['joinedAt'] is Timestamp
          ? (data['joinedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'displayName': displayName.trim(),
      'avatarColor': avatarColor.clamp(0, 7),
      'role': role.value,
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }
}
