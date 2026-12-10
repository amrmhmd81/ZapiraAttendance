import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus {
  attending('attending'),
  absent('absent'),
  pending('pending');

  const AttendanceStatus(this.value);
  final String value;

  static AttendanceStatus fromValue(String? raw) {
    switch (raw) {
      case 'attending':
        return AttendanceStatus.attending;
      case 'absent':
        return AttendanceStatus.absent;
      default:
        return AttendanceStatus.pending;
    }
  }
}

class AttendanceVote {
  const AttendanceVote({
    required this.dateKey,
    required this.uid,
    required this.displayName,
    required this.status,
    this.note = '',
    this.attendedSessionIds = const [],
    required this.updatedAt,
  });

  final String dateKey;
  final String uid;
  final String displayName;
  final AttendanceStatus status;
  final String note;

  /// Specific session IDs the member plans to attend on [dateKey].
  /// When empty and [status] == [AttendanceStatus.attending], implies all
  /// sessions scheduled for that day.
  final List<String> attendedSessionIds;
  final DateTime updatedAt;

  String get docId => '${dateKey}_$uid';

  factory AttendanceVote.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return AttendanceVote(
      dateKey: data['dateKey'] as String? ?? '',
      uid: data['uid'] as String? ?? '',
      displayName: (data['displayName'] as String? ?? '').trim(),
      status: AttendanceStatus.fromValue(data['status'] as String?),
      note: (data['note'] as String? ?? '').trim(),
      attendedSessionIds: List<String>.from(
        data['attendedSessionIds'] as List? ?? const [],
      ),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'dateKey': dateKey,
      'uid': uid,
      'displayName': displayName.trim(),
      'status': status == AttendanceStatus.attending ? 'attending' : 'absent',
      'note': note.trim(),
      'attendedSessionIds': status == AttendanceStatus.attending
          ? attendedSessionIds.take(30).toList()
          : <String>[],
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
