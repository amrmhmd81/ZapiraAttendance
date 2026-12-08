import '../models/class_session.dart';
import '../models/group_model.dart';
import 'date_key_utils.dart';

class VotingPolicyResult {
  const VotingPolicyResult({
    required this.canVote,
    required this.windowStart,
    required this.windowEnd,
  });

  final bool canVote;
  final DateTime windowStart;
  final DateTime windowEnd;
}

class VotingPolicy {
  VotingPolicy._();

  /// Evaluates whether voting is currently open for [targetDate] according to
  /// the group's admin-configured voting rules.
  ///
  /// Default mode ([VotingWindowMode.dayBefore]):
  /// Members can vote ONLY on the day before [targetDate] up to
  /// [GroupModel.votingCutoffHour]:[GroupModel.votingCutoffMinute].
  static VotingPolicyResult evaluate({
    required GroupModel group,
    required DateTime targetDate,
    required List<ClassSession> daySessions,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final targetDay = DateKeyUtils.dateOnly(targetDate);
    final cutoffH = group.votingCutoffHour.clamp(0, 23);
    final cutoffM = group.votingCutoffMinute.clamp(0, 59);

    switch (group.votingWindowMode) {
      case VotingWindowMode.dayBefore:
        final dayBefore = targetDay.subtract(const Duration(days: 1));
        final start = DateTime(dayBefore.year, dayBefore.month, dayBefore.day);
        final end = DateTime(
          dayBefore.year,
          dayBefore.month,
          dayBefore.day,
          cutoffH,
          cutoffM,
          59,
        );
        return VotingPolicyResult(
          canVote: !current.isBefore(start) && !current.isAfter(end),
          windowStart: start,
          windowEnd: end,
        );

      case VotingWindowMode.daysBefore:
        final days = group.votingWindowValue.clamp(0, 365);
        final startDay = targetDay.subtract(Duration(days: days == 0 ? 0 : days));
        final start = DateTime(startDay.year, startDay.month, startDay.day);
        final endDay = days == 0
            ? targetDay
            : targetDay.subtract(const Duration(days: 1));
        final end = DateTime(
          endDay.year,
          endDay.month,
          endDay.day,
          cutoffH,
          cutoffM,
          59,
        );
        return VotingPolicyResult(
          canVote: !current.isBefore(start) && !current.isAfter(end),
          windowStart: start,
          windowEnd: end,
        );

      case VotingWindowMode.hoursBefore:
        final hours = group.votingWindowValue.clamp(1, 168);
        final earliestMinutes = daySessions.isEmpty
            ? 9 * 60
            : daySessions
                .map((s) => s.startMinutes)
                .reduce((a, b) => a < b ? a : b);
        final sessionStart = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          earliestMinutes ~/ 60,
          earliestMinutes % 60,
        );
        final start = sessionStart.subtract(Duration(hours: hours));
        return VotingPolicyResult(
          canVote: !current.isBefore(start) && !current.isAfter(sessionStart),
          windowStart: start,
          windowEnd: sessionStart,
        );

      case VotingWindowMode.alwaysOpen:
        final start = DateTime(2020, 1, 1);
        final end = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          23,
          59,
          59,
        );
        return VotingPolicyResult(
          canVote: !current.isAfter(end),
          windowStart: start,
          windowEnd: end,
        );
    }
  }
}
