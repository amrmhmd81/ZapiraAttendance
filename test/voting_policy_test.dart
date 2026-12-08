import 'package:flutter_test/flutter_test.dart';
import 'package:zapira_attendance/data/services/app_update_service.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/domain/utils/voting_policy.dart';

void main() {
  final baseGroup = GroupModel(
    id: 'g1',
    name: 'CS Squad',
    adminId: 'admin1',
    inviteCode: 'ZAP123',
    memberIds: const ['admin1', 'u2'],
    votingWindowMode: VotingWindowMode.dayBefore,
    votingWindowValue: 1,
    votingCutoffHour: 23,
    votingCutoffMinute: 59,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  final sampleSession = ClassSession(
    id: 's1',
    title: 'Algorithms',
    type: SessionType.lecture,
    isRecurring: false,
    dateKey: '2026-12-10',
    startMinutes: 10 * 60, // 10:00 AM
    endMinutes: 12 * 60,
    createdBy: 'admin1',
    createdAt: DateTime(2026, 1, 1),
  );

  group('VotingPolicy', () {
    test('blocks voting when no classes are scheduled on targetDate', () {
      final target = DateTime(2026, 12, 10);
      final result = VotingPolicy.evaluate(
        group: baseGroup,
        targetDate: target,
        daySessions: const [],
        now: DateTime(2026, 12, 9, 20, 30),
      );
      expect(result.canVote, isFalse);
      expect(result.reason, VotingBlockReason.noSessions);
    });

    test('dayBefore allows voting ONLY on the day preceding targetDate', () {
      final target = DateTime(2026, 12, 10);

      // Two days before -> closed
      expect(
        VotingPolicy.evaluate(
          group: baseGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 8, 22, 0),
        ).canVote,
        isFalse,
      );

      // Day before -> open
      expect(
        VotingPolicy.evaluate(
          group: baseGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 9, 20, 30),
        ).canVote,
        isTrue,
      );

      // On the class day itself -> closed
      expect(
        VotingPolicy.evaluate(
          group: baseGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 10, 8, 0),
        ).canVote,
        isFalse,
      );
    });

    test('dayBefore respects admin custom cutoff time', () {
      final strictGroup = baseGroup.copyWith(
        votingCutoffHour: 21,
        votingCutoffMinute: 0,
      );
      final target = DateTime(2026, 12, 10);

      expect(
        VotingPolicy.evaluate(
          group: strictGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 9, 20, 59),
        ).canVote,
        isTrue,
      );

      expect(
        VotingPolicy.evaluate(
          group: strictGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 9, 21, 5),
        ).canVote,
        isFalse,
      );
    });

    test('hoursBefore uses earliest session start time', () {
      final hoursGroup = baseGroup.copyWith(
        votingWindowMode: VotingWindowMode.hoursBefore,
        votingWindowValue: 12,
      );
      final target = DateTime(2026, 12, 10);

      // 13 hours before -> closed
      expect(
        VotingPolicy.evaluate(
          group: hoursGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 9, 21, 0),
        ).canVote,
        isFalse,
      );

      // 11 hours before -> open
      expect(
        VotingPolicy.evaluate(
          group: hoursGroup,
          targetDate: target,
          daySessions: [sampleSession],
          now: DateTime(2026, 12, 9, 23, 0),
        ).canVote,
        isTrue,
      );
    });
  });

  group('AppUpdateService semver comparison', () {
    test('detects newer versions accurately', () {
      expect(AppUpdateService.isNewerVersion('v1.1.0', '1.0.0'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.1.1', '1.1.0'), isTrue);
      expect(AppUpdateService.isNewerVersion('2.0.0', '1.9.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.1.0', '1.1.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('1.0.9', '1.1.0'), isFalse);
    });
  });

  group('DateKeyUtils & ClassSession', () {
    test('extractInviteCode handles raw code, web URL, and custom scheme', () {
      expect(DateKeyUtils.extractInviteCode('zap84k'), 'ZAP84K');
      expect(
        DateKeyUtils.extractInviteCode(
          'https://zapira-attendance-81.web.app/join/abc123',
        ),
        'ABC123',
      );
      expect(
        DateKeyUtils.extractInviteCode('zapira://join/xyz789'),
        'XYZ789',
      );
      expect(
        DateKeyUtils.extractLinkCode(
          'https://zapira-attendance-81.web.app/link/k7m9p2',
        ),
        'K7M9P2',
      );
      expect(DateKeyUtils.extractLinkCode('k7m-9p2'), 'K7M9P2');
    });

    test('recurring session matches weekly weekday and skips excludedDates', () {
      final session = ClassSession(
        id: 's2',
        title: 'OS Section',
        type: SessionType.section,
        isRecurring: true,
        weekday: DateTime.sunday,
        excludedDates: const ['2026-12-13'],
        startMinutes: 9 * 60,
        endMinutes: 11 * 60,
        createdBy: 'admin1',
        createdAt: DateTime(2026, 1, 1),
      );

      // 2026-12-06 is Sunday
      expect(session.occursOnDate(DateTime(2026, 12, 6)), isTrue);
      // 2026-12-07 is Monday
      expect(session.occursOnDate(DateTime(2026, 12, 7)), isFalse);
      // 2026-12-13 is excluded Sunday
      expect(session.occursOnDate(DateTime(2026, 12, 13)), isFalse);
    });
  });
}
