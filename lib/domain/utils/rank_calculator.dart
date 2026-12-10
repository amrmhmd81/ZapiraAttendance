import '../models/attendance_vote.dart';
import '../models/class_session.dart';
import '../models/group_member.dart';
import '../models/group_model.dart';
import 'date_key_utils.dart';

enum RankTier {
  bronze(0, 40),
  silver(40, 60),
  gold(60, 80),
  platinum(80, 95),
  diamond(95, 100);

  const RankTier(this.minPercent, this.nextThreshold);

  final int minPercent;
  final int nextThreshold;

  static RankTier fromPercent(double percent, {required int totalClassDays}) {
    if (totalClassDays == 0) return RankTier.bronze;
    if (percent >= 95) return RankTier.diamond;
    if (percent >= 80) return RankTier.platinum;
    if (percent >= 60) return RankTier.gold;
    if (percent >= 40) return RankTier.silver;
    return RankTier.bronze;
  }

  RankTier? get nextTier => switch (this) {
        RankTier.bronze => RankTier.silver,
        RankTier.silver => RankTier.gold,
        RankTier.gold => RankTier.platinum,
        RankTier.platinum => RankTier.diamond,
        RankTier.diamond => null,
      };
}

class MemberRankStats {
  const MemberRankStats({
    required this.member,
    required this.attendedDays,
    required this.totalClassDays,
    required this.attendancePercent,
    required this.currentStreak,
    required this.rank,
    required this.progressToNext,
  });

  final GroupMember member;
  final int attendedDays;
  final int totalClassDays;
  final double attendancePercent;
  final int currentStreak;
  final RankTier rank;
  final double progressToNext;
}

class RankCalculator {
  RankCalculator._();

  /// Computes attendance stats & Rank Tier (Bronze -> Diamond) for every member
  /// over the current semester (from term start up to [today], counting ONLY
  /// days that actually had at least one scheduled lecture/section/event).
  static List<MemberRankStats> compute({
    required GroupModel group,
    required List<GroupMember> members,
    required List<ClassSession> sessions,
    required List<AttendanceVote> allVotes,
    DateTime? today,
  }) {
    final endDay = DateKeyUtils.dateOnly(today ?? DateTime.now());
    final rawStart = (group.termStartDateKey != null &&
            group.termStartDateKey!.isNotEmpty)
        ? DateKeyUtils.fromDateKey(group.termStartDateKey!)
        : DateKeyUtils.dateOnly(group.createdAt);

    // Cap lookback to 150 days for predictable performance
    final earliestAllowed = endDay.subtract(const Duration(days: 150));
    final startDay =
        rawStart.isBefore(earliestAllowed) ? earliestAllowed : rawStart;

    // Collect every real class day in [startDay .. endDay]
    final classDayKeys = <String>[];
    if (!startDay.isAfter(endDay)) {
      var cursor = startDay;
      while (!cursor.isAfter(endDay)) {
        final hasClass = sessions.any(
          (s) => s.occursOnDate(cursor, group: group),
        );
        if (hasClass) {
          classDayKeys.add(DateKeyUtils.toDateKey(cursor));
        }
        cursor = cursor.add(const Duration(days: 1));
      }
    }

    // Index attending votes by uid -> Set<dateKey>
    final attendedByUid = <String, Set<String>>{};
    for (final v in allVotes) {
      if (v.status == AttendanceStatus.attending) {
        attendedByUid.putIfAbsent(v.uid, () => <String>{}).add(v.dateKey);
      }
    }

    final totalDays = classDayKeys.length;
    final stats = members.map((member) {
      final memberAttendedDates = attendedByUid[member.uid] ?? const <String>{};
      var attended = 0;
      for (final key in classDayKeys) {
        if (memberAttendedDates.contains(key)) attended++;
      }

      // Consecutive streak from most recent class day backward
      var streak = 0;
      for (var i = classDayKeys.length - 1; i >= 0; i--) {
        if (memberAttendedDates.contains(classDayKeys[i])) {
          streak++;
        } else {
          break;
        }
      }

      final percent = totalDays == 0 ? 0.0 : (attended / totalDays) * 100.0;
      final rank = RankTier.fromPercent(percent, totalClassDays: totalDays);

      double progress;
      if (rank == RankTier.diamond) {
        progress = 1.0;
      } else {
        final span = (rank.nextThreshold - rank.minPercent).clamp(1, 100);
        progress = ((percent - rank.minPercent) / span).clamp(0.0, 1.0);
      }

      return MemberRankStats(
        member: member,
        attendedDays: attended,
        totalClassDays: totalDays,
        attendancePercent: percent,
        currentStreak: streak,
        rank: rank,
        progressToNext: progress,
      );
    }).toList();

    stats.sort((a, b) {
      final pDiff = b.attendancePercent.compareTo(a.attendancePercent);
      if (pDiff != 0) return pDiff;
      final dDiff = b.attendedDays.compareTo(a.attendedDays);
      if (dDiff != 0) return dDiff;
      final sDiff = b.currentStreak.compareTo(a.currentStreak);
      if (sDiff != 0) return sDiff;
      return a.member.displayName
          .toLowerCase()
          .compareTo(b.member.displayName.toLowerCase());
    });

    return stats;
  }
}
