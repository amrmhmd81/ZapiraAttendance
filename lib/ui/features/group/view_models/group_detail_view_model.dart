import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zapira_attendance/data/repositories/group_repository.dart';
import 'package:zapira_attendance/data/services/notification_service.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_member.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/models/guest_user.dart';
import 'package:zapira_attendance/domain/models/join_request.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/domain/utils/voting_policy.dart';

class MemberAttendanceRow {
  const MemberAttendanceRow({
    required this.member,
    required this.status,
    this.note = '',
    this.updatedAt,
  });

  final GroupMember member;
  final AttendanceStatus status;
  final String note;
  final DateTime? updatedAt;
}

class GroupDetailViewModel extends ChangeNotifier {
  GroupDetailViewModel({
    required this.groupId,
    required this.currentUser,
    required GroupRepository repository,
    NotificationService? notificationService,
    String localeCode = 'ar',
  })  : _repo = repository,
        _notifications = notificationService,
        _localeCode = localeCode {
    _selectedDate = DateKeyUtils.tomorrow();
    _init();
  }

  final String groupId;
  final GuestUser currentUser;
  final GroupRepository _repo;
  final NotificationService? _notifications;
  final String _localeCode;

  GroupModel? _group;
  GroupModel? get group => _group;

  List<GroupMember> _members = const [];
  List<GroupMember> get members => _members;

  List<ClassSession> _sessions = const [];
  List<ClassSession> get sessions => _sessions;

  List<JoinRequest> _joinRequests = const [];
  List<JoinRequest> get joinRequests => _joinRequests;

  late DateTime _selectedDate;
  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => DateKeyUtils.toDateKey(_selectedDate);

  List<AttendanceVote> _selectedDayVotes = const [];
  List<AttendanceVote> get selectedDayVotes => _selectedDayVotes;

  List<AttendanceVote> _tomorrowVotes = const [];
  List<AttendanceVote> get tomorrowVotes => _tomorrowVotes;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  bool get isAdmin => _group?.isAdmin(currentUser.uid) ?? false;

  StreamSubscription<GroupModel?>? _groupSub;
  StreamSubscription<List<GroupMember>>? _membersSub;
  StreamSubscription<List<ClassSession>>? _sessionsSub;
  StreamSubscription<List<JoinRequest>>? _requestsSub;
  StreamSubscription<List<AttendanceVote>>? _selectedVotesSub;
  StreamSubscription<List<AttendanceVote>>? _tomorrowVotesSub;

  void _init() {
    _groupSub = _repo.streamGroup(groupId).listen((g) {
      final wasAdmin = isAdmin;
      _group = g;
      _isLoading = false;
      if (g != null && g.isAdmin(currentUser.uid) && !wasAdmin) {
        _bindAdminStreams();
      }
      _syncLocalReminders();
      notifyListeners();
    });

    _membersSub = _repo.streamMembers(groupId).listen((m) {
      _members = m;
      notifyListeners();
    });

    _sessionsSub = _repo.streamSessions(groupId).listen((s) {
      _sessions = s;
      _syncLocalReminders();
      notifyListeners();
    });

    final tomorrowKey = DateKeyUtils.toDateKey(DateKeyUtils.tomorrow());
    _tomorrowVotesSub = _repo
        .streamVotesForDate(groupId: groupId, dateKey: tomorrowKey)
        .listen((v) {
      _tomorrowVotes = v;
      notifyListeners();
    });

    _bindSelectedDateVotes();
  }

  void _bindAdminStreams() {
    _requestsSub?.cancel();
    _requestsSub = _repo.streamPendingJoinRequests(groupId).listen((reqs) {
      _joinRequests = reqs;
      notifyListeners();
    });
  }

  void _bindSelectedDateVotes() {
    _selectedVotesSub?.cancel();
    _selectedVotesSub = _repo
        .streamVotesForDate(groupId: groupId, dateKey: selectedDateKey)
        .listen((v) {
      _selectedDayVotes = v;
      notifyListeners();
    });
  }

  void selectDate(DateTime date) {
    final normalized = DateKeyUtils.dateOnly(date);
    if (DateKeyUtils.toDateKey(normalized) == selectedDateKey) return;
    _selectedDate = normalized;
    _bindSelectedDateVotes();
    notifyListeners();
  }

  List<ClassSession> sessionsForDate(DateTime date) {
    final list = _sessions.where((s) => s.occursOnDate(date)).toList();
    list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return list;
  }

  List<ClassSession> get tomorrowSessions =>
      sessionsForDate(DateKeyUtils.tomorrow());

  List<ClassSession> get selectedDateSessions => sessionsForDate(_selectedDate);

  void _syncLocalReminders() {
    final g = _group;
    final notifications = _notifications;
    if (g == null || notifications == null) return;
    notifications.syncGroupClassReminders(
      groupId: g.id,
      groupName: g.name,
      hour: g.notificationHour,
      minute: g.notificationMinute,
      sessions: _sessions,
      localeCode: _localeCode,
    );
  }

  VotingPolicyResult evaluateVotingForDate(DateTime date, [DateTime? now]) {
    final g = _group;
    if (g == null) {
      return VotingPolicyResult(
        canVote: false,
        reason: VotingBlockReason.outsideWindow,
        windowStart: DateTime.now(),
        windowEnd: DateTime.now(),
      );
    }
    return VotingPolicy.evaluate(
      group: g,
      targetDate: date,
      daySessions: sessionsForDate(date),
      now: now,
    );
  }

  List<MemberAttendanceRow> buildAttendanceRows(
    List<AttendanceVote> votes,
  ) {
    final voteMap = {for (final v in votes) v.uid: v};
    final rows = _members.map((member) {
      final vote = voteMap[member.uid];
      return MemberAttendanceRow(
        member: member,
        status: vote?.status ?? AttendanceStatus.pending,
        note: vote?.note ?? '',
        updatedAt: vote?.updatedAt,
      );
    }).toList();

    // Sort: attending first, then absent, then pending, then alphabetically
    rows.sort((a, b) {
      final orderDiff = _statusRank(a.status) - _statusRank(b.status);
      if (orderDiff != 0) return orderDiff;
      return a.member.displayName
          .toLowerCase()
          .compareTo(b.member.displayName.toLowerCase());
    });
    return rows;
  }

  int _statusRank(AttendanceStatus s) => switch (s) {
        AttendanceStatus.attending => 0,
        AttendanceStatus.absent => 1,
        AttendanceStatus.pending => 2,
      };

  AttendanceVote? myVoteFor(List<AttendanceVote> votes) {
    for (final v in votes) {
      if (v.uid == currentUser.uid) return v;
    }
    return null;
  }

  Future<void> castVote({
    required DateTime date,
    required AttendanceStatus status,
    String note = '',
  }) async {
    final dateKey = DateKeyUtils.toDateKey(date);
    final vote = AttendanceVote(
      dateKey: dateKey,
      uid: currentUser.uid,
      displayName: currentUser.displayName,
      status: status,
      note: note,
      updatedAt: DateTime.now(),
    );
    await _repo.submitVote(groupId: groupId, vote: vote);
  }

  Future<void> addSession(ClassSession session) async {
    await _repo.addSession(groupId: groupId, session: session);
  }

  Future<void> updateSession(ClassSession session) async {
    await _repo.updateSession(groupId: groupId, session: session);
  }

  Future<void> deleteSession(String sessionId) async {
    await _repo.deleteSession(groupId: groupId, sessionId: sessionId);
  }

  Future<void> approveRequest(JoinRequest req) async {
    await _repo.approveJoinRequest(groupId: groupId, request: req);
  }

  Future<void> rejectRequest(String uid) async {
    await _repo.rejectJoinRequest(groupId: groupId, uid: uid);
  }

  Future<void> kickMember(String memberUid) async {
    await _repo.kickMember(groupId: groupId, memberUid: memberUid);
  }

  Future<void> leaveGroup() async {
    await _repo.leaveGroup(groupId: groupId, uid: currentUser.uid);
  }

  Future<void> deleteGroup() async {
    final g = _group;
    if (g == null) return;
    await _repo.deleteGroup(g);
  }

  Future<String?> regenerateInviteCode() async {
    final g = _group;
    if (g == null) return null;
    return _repo.regenerateInviteCode(g);
  }

  Future<void> updateSettings(GroupModel updated) async {
    await _repo.updateGroupSettings(updated);
  }

  Future<void> sendReminderNow({
    required String title,
    required String body,
  }) async {
    final tomorrowKey = DateKeyUtils.toDateKey(DateKeyUtils.tomorrow());
    await _repo.sendManualReminder(
      groupId: groupId,
      title: title,
      body: body,
      dateKey: tomorrowKey,
      createdBy: currentUser.uid,
    );
  }

  @override
  void dispose() {
    _groupSub?.cancel();
    _membersSub?.cancel();
    _sessionsSub?.cancel();
    _requestsSub?.cancel();
    _selectedVotesSub?.cancel();
    _tomorrowVotesSub?.cancel();
    super.dispose();
  }
}
