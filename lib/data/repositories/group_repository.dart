import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/models/activity_event.dart';
import '../../domain/models/attendance_vote.dart';
import '../../domain/models/class_session.dart';
import '../../domain/models/group_member.dart';
import '../../domain/models/group_model.dart';
import '../../domain/models/guest_user.dart';
import '../../domain/models/join_request.dart';
import '../../domain/utils/date_key_utils.dart';
import '../services/push_api_service.dart';

class GroupRepository {
  GroupRepository({
    FirebaseFirestore? firestore,
    PushApiService? pushApiService,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _pushApi = pushApiService;

  final FirebaseFirestore _db;
  final PushApiService? _pushApi;

  CollectionReference<Map<String, dynamic>> get _groupsRef =>
      _db.collection('groups');
  CollectionReference<Map<String, dynamic>> get _inviteCodesRef =>
      _db.collection('inviteCodes');

  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String _generateInviteCode() {
    final rng = Random.secure();
    return List.generate(
      6,
      (_) => _codeAlphabet[rng.nextInt(_codeAlphabet.length)],
    ).join();
  }

  Stream<List<GroupModel>> streamUserGroups(String uid) {
    return _groupsRef
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final groups = snap.docs.map(GroupModel.fromFirestore).toList();
      groups.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return groups;
    });
  }

  Stream<GroupModel?> streamGroup(String groupId) {
    return _groupsRef.doc(groupId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GroupModel.fromFirestore(doc);
    });
  }

  Future<GroupModel> createGroup({
    required GuestUser creator,
    required String name,
    String description = '',
  }) async {
    final groupRef = _groupsRef.doc();
    final now = DateTime.now();
    final code = _generateInviteCode();

    final group = GroupModel(
      id: groupRef.id,
      name: name.trim(),
      description: description.trim(),
      adminId: creator.uid,
      inviteCode: code,
      memberIds: [creator.uid],
      timezoneOffsetMinutes: now.timeZoneOffset.inMinutes.clamp(-720, 840),
      createdAt: now,
      updatedAt: now,
    );

    final adminMember = GroupMember(
      uid: creator.uid,
      displayName: creator.displayName,
      avatarColor: creator.avatarColor,
      role: MemberRole.admin,
      joinedAt: now,
    );

    final batch = _db.batch();
    batch.set(groupRef, group.toFirestore());
    batch.set(
      groupRef.collection('members').doc(creator.uid),
      adminMember.toFirestore(),
    );
    batch.set(_inviteCodesRef.doc(code), {
      'groupId': groupRef.id,
      'groupName': group.name,
      'adminId': creator.uid,
      'createdAt': Timestamp.fromDate(now),
    });

    await batch.commit();
    return group;
  }

  Future<InvitePreview?> lookupInviteCode(String rawInput) async {
    final code = DateKeyUtils.extractInviteCode(rawInput);
    if (code.length < 6) return null;
    final doc = await _inviteCodesRef.doc(code).get();
    if (!doc.exists) return null;
    return InvitePreview.fromFirestore(doc);
  }

  Future<void> submitJoinRequest({
    required String groupId,
    required GuestUser guest,
    String message = '',
  }) async {
    final ref = _groupsRef
        .doc(groupId)
        .collection('joinRequests')
        .doc(guest.uid);
    final now = DateTime.now();
    final req = JoinRequest(
      uid: guest.uid,
      displayName: guest.displayName,
      avatarColor: guest.avatarColor,
      status: JoinRequestStatus.pending,
      message: message.trim(),
      createdAt: now,
      reviewedAt: null,
    );
    await ref.set(req.toFirestore());
    await _pushApi?.notifyJoinRequest(groupId: groupId);
  }

  Stream<JoinRequest?> streamMyJoinRequest(String groupId, String uid) {
    return _groupsRef
        .doc(groupId)
        .collection('joinRequests')
        .doc(uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return JoinRequest.fromFirestore(doc);
    });
  }

  Future<void> cancelJoinRequest(String groupId, String uid) async {
    await _groupsRef
        .doc(groupId)
        .collection('joinRequests')
        .doc(uid)
        .delete();
  }

  Stream<List<JoinRequest>> streamPendingJoinRequests(String groupId) {
    return _groupsRef
        .doc(groupId)
        .collection('joinRequests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(JoinRequest.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> approveJoinRequest({
    required String groupId,
    required JoinRequest request,
  }) async {
    final groupRef = _groupsRef.doc(groupId);
    final now = DateTime.now();
    final member = GroupMember(
      uid: request.uid,
      displayName: request.displayName,
      avatarColor: request.avatarColor,
      role: MemberRole.member,
      joinedAt: now,
    );

    final batch = _db.batch();
    batch.update(
      groupRef.collection('joinRequests').doc(request.uid),
      {
        'status': 'approved',
        'reviewedAt': Timestamp.fromDate(now),
      },
    );
    batch.set(
      groupRef.collection('members').doc(request.uid),
      member.toFirestore(),
    );
    batch.update(groupRef, {
      'memberIds': FieldValue.arrayUnion([request.uid]),
      'updatedAt': Timestamp.fromDate(now),
    });

    await batch.commit();
    await _pushApi?.notifyJoinResult(
      groupId: groupId,
      targetUid: request.uid,
      status: 'approved',
    );
  }

  Future<void> rejectJoinRequest({
    required String groupId,
    required String uid,
  }) async {
    await _groupsRef.doc(groupId).collection('joinRequests').doc(uid).update({
      'status': 'rejected',
      'reviewedAt': Timestamp.fromDate(DateTime.now()),
    });
    await _pushApi?.notifyJoinResult(
      groupId: groupId,
      targetUid: uid,
      status: 'rejected',
    );
  }

  Stream<List<GroupMember>> streamMembers(String groupId) {
    return _groupsRef.doc(groupId).collection('members').snapshots().map((
      snap,
    ) {
      final list = snap.docs.map(GroupMember.fromFirestore).toList();
      list.sort((a, b) {
        if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
        return a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            );
      });
      return list;
    });
  }

  Future<void> kickMember({
    required String groupId,
    required String memberUid,
  }) async {
    final groupRef = _groupsRef.doc(groupId);
    final batch = _db.batch();
    batch.delete(groupRef.collection('members').doc(memberUid));
    batch.update(groupRef, {
      'memberIds': FieldValue.arrayRemove([memberUid]),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
    await batch.commit();
  }

  Future<void> leaveGroup({
    required String groupId,
    required String uid,
  }) async {
    final groupRef = _groupsRef.doc(groupId);
    final batch = _db.batch();
    batch.delete(groupRef.collection('members').doc(uid));
    batch.update(groupRef, {
      'memberIds': FieldValue.arrayRemove([uid]),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
    await batch.commit();
  }

  Future<void> deleteGroup(GroupModel group) async {
    final batch = _db.batch();
    batch.delete(_inviteCodesRef.doc(group.inviteCode));
    batch.delete(
      _groupsRef.doc(group.id).collection('members').doc(group.adminId),
    );
    batch.delete(_groupsRef.doc(group.id));
    await batch.commit();
  }

  Future<String> regenerateInviteCode(GroupModel group) async {
    final newCode = _generateInviteCode();
    final now = DateTime.now();
    final batch = _db.batch();
    batch.delete(_inviteCodesRef.doc(group.inviteCode));
    batch.set(_inviteCodesRef.doc(newCode), {
      'groupId': group.id,
      'groupName': group.name,
      'adminId': group.adminId,
      'createdAt': Timestamp.fromDate(now),
    });
    batch.update(_groupsRef.doc(group.id), {
      'inviteCode': newCode,
      'updatedAt': Timestamp.fromDate(now),
    });
    await batch.commit();
    return newCode;
  }

  Future<void> updateGroupSettings(GroupModel updated) async {
    final now = DateTime.now();
    final batch = _db.batch();
    batch.update(_groupsRef.doc(updated.id), {
      'name': updated.name.trim(),
      'description': updated.description.trim(),
      'notificationHour': updated.notificationHour.clamp(0, 23),
      'notificationMinute': updated.notificationMinute.clamp(0, 59),
      'timezoneOffsetMinutes': updated.timezoneOffsetMinutes.clamp(-720, 840),
      'votingWindowMode': updated.votingWindowMode.value,
      'votingWindowValue': updated.votingWindowValue.clamp(0, 365),
      'votingCutoffHour': updated.votingCutoffHour.clamp(0, 23),
      'votingCutoffMinute': updated.votingCutoffMinute.clamp(0, 59),
      'termName': updated.termName.trim(),
      'termStartDateKey': (updated.termStartDateKey?.isNotEmpty ?? false)
          ? updated.termStartDateKey
          : null,
      'termEndDateKey': (updated.termEndDateKey?.isNotEmpty ?? false)
          ? updated.termEndDateKey
          : null,
      'pausedPeriods':
          updated.pausedPeriods.take(20).map((p) => p.toMap()).toList(),
      'updatedAt': Timestamp.fromDate(now),
    });
    batch.update(_inviteCodesRef.doc(updated.inviteCode), {
      'groupName': updated.name.trim(),
    });
    await batch.commit();
  }

  // ---- Sessions (Lectures & Sections) ----

  Stream<List<ClassSession>> streamSessions(String groupId) {
    return _groupsRef.doc(groupId).collection('sessions').snapshots().map((
      snap,
    ) {
      final list = snap.docs.map(ClassSession.fromFirestore).toList();
      list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
      return list;
    });
  }

  Future<void> addSession({
    required String groupId,
    required ClassSession session,
  }) async {
    await _groupsRef
        .doc(groupId)
        .collection('sessions')
        .add(session.toFirestore());
  }

  Future<void> updateSession({
    required String groupId,
    required ClassSession session,
  }) async {
    await _groupsRef
        .doc(groupId)
        .collection('sessions')
        .doc(session.id)
        .set(session.toFirestore());
  }

  Future<void> deleteSession({
    required String groupId,
    required String sessionId,
  }) async {
    await _groupsRef
        .doc(groupId)
        .collection('sessions')
        .doc(sessionId)
        .delete();
  }

  Future<void> cancelSessionForDate({
    required String groupId,
    required ClassSession session,
    required String dateKey,
  }) async {
    if (!session.isRecurring) {
      await deleteSession(groupId: groupId, sessionId: session.id);
      return;
    }
    final nextExcluded = {...session.excludedDates, dateKey}.toList()..sort();
    await updateSession(
      groupId: groupId,
      session: session.copyWith(excludedDates: nextExcluded.take(100).toList()),
    );
  }

  Future<void> restoreSessionDate({
    required String groupId,
    required ClassSession session,
    required String dateKey,
  }) async {
    final nextExcluded =
        session.excludedDates.where((d) => d != dateKey).toList();
    await updateSession(
      groupId: groupId,
      session: session.copyWith(excludedDates: nextExcluded),
    );
  }

  // ---- Attendance Votes ----

  Stream<List<AttendanceVote>> streamAllVotes(String groupId) {
    return _groupsRef
        .doc(groupId)
        .collection('votes')
        .snapshots()
        .map((snap) => snap.docs.map(AttendanceVote.fromFirestore).toList());
  }

  Stream<List<AttendanceVote>> streamVotesForDate({
    required String groupId,
    required String dateKey,
  }) {
    return _groupsRef
        .doc(groupId)
        .collection('votes')
        .where('dateKey', isEqualTo: dateKey)
        .snapshots()
        .map((snap) => snap.docs.map(AttendanceVote.fromFirestore).toList());
  }

  Future<void> submitVote({
    required String groupId,
    required AttendanceVote vote,
  }) async {
    await _groupsRef
        .doc(groupId)
        .collection('votes')
        .doc(vote.docId)
        .set(vote.toFirestore());
  }

  // ---- Mini Activity Feed ----

  Stream<List<ActivityEvent>> streamRecentActivities(
    String groupId, {
    int limit = 15,
  }) {
    return _groupsRef
        .doc(groupId)
        .collection('activities')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(ActivityEvent.fromFirestore).toList());
  }

  Future<void> recordActivity({
    required String groupId,
    required ActivityEvent event,
  }) async {
    await _groupsRef
        .doc(groupId)
        .collection('activities')
        .add(event.toFirestore());
  }

  // ---- Nudge Member ----

  Future<NudgeResult> nudgeMember({
    required String groupId,
    required String targetUid,
    required String dateKey,
  }) async {
    final api = _pushApi;
    if (api == null) return NudgeResult.failed;
    return api.nudgeMember(
      groupId: groupId,
      targetUid: targetUid,
      dateKey: dateKey,
    );
  }

  // ---- Manual Reminder Trigger ----

  Future<void> sendManualReminder({
    required String groupId,
    required String title,
    required String body,
    required String dateKey,
    required String createdBy,
  }) async {
    await _groupsRef.doc(groupId).collection('reminders').add({
      'title': title.trim(),
      'body': body.trim(),
      'dateKey': dateKey,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
    await _pushApi?.notifyManualReminder(
      groupId: groupId,
      title: title.trim(),
      body: body.trim(),
      dateKey: dateKey,
    );
  }
}
