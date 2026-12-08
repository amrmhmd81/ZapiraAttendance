import 'package:cloud_firestore/cloud_firestore.dart';

enum JoinRequestStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const JoinRequestStatus(this.value);
  final String value;

  static JoinRequestStatus fromValue(String? raw) {
    return JoinRequestStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => JoinRequestStatus.pending,
    );
  }
}

class JoinRequest {
  const JoinRequest({
    required this.uid,
    required this.displayName,
    required this.avatarColor,
    required this.status,
    this.message = '',
    required this.createdAt,
    this.reviewedAt,
  });

  final String uid;
  final String displayName;
  final int avatarColor;
  final JoinRequestStatus status;
  final String message;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  factory JoinRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return JoinRequest(
      uid: doc.id,
      displayName: (data['displayName'] as String? ?? '').trim(),
      avatarColor: (data['avatarColor'] as num?)?.toInt().clamp(0, 7) ?? 0,
      status: JoinRequestStatus.fromValue(data['status'] as String?),
      message: (data['message'] as String? ?? '').trim(),
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      reviewedAt: data['reviewedAt'] is Timestamp
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'displayName': displayName.trim(),
      'avatarColor': avatarColor.clamp(0, 7),
      'status': status.value,
      'message': message.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    };
  }
}

class InvitePreview {
  const InvitePreview({
    required this.code,
    required this.groupId,
    required this.groupName,
    required this.adminId,
  });

  final String code;
  final String groupId;
  final String groupName;
  final String adminId;

  factory InvitePreview.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return InvitePreview(
      code: doc.id,
      groupId: data['groupId'] as String? ?? '',
      groupName: data['groupName'] as String? ?? '',
      adminId: data['adminId'] as String? ?? '',
    );
  }
}
