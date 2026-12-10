import 'package:cloud_firestore/cloud_firestore.dart';
import 'attendance_vote.dart';

class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.uid,
    required this.displayName,
    required this.avatarColor,
    required this.dateKey,
    required this.fromStatus,
    required this.toStatus,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String displayName;
  final int avatarColor;
  final String dateKey;
  final AttendanceStatus fromStatus;
  final AttendanceStatus toStatus;
  final DateTime createdAt;

  factory ActivityEvent.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return ActivityEvent(
      id: doc.id,
      uid: data['uid'] as String? ?? '',
      displayName: (data['displayName'] as String? ?? '').trim(),
      avatarColor: (data['avatarColor'] as num?)?.toInt().clamp(0, 7) ?? 0,
      dateKey: data['dateKey'] as String? ?? '',
      fromStatus: AttendanceStatus.fromValue(data['fromStatus'] as String?),
      toStatus: AttendanceStatus.fromValue(data['toStatus'] as String?),
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'displayName': displayName.trim(),
      'avatarColor': avatarColor.clamp(0, 7),
      'dateKey': dateKey,
      'fromStatus': fromStatus.value,
      'toStatus':
          toStatus == AttendanceStatus.attending ? 'attending' : 'absent',
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
