import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/data/services/push_api_service.dart';
import 'package:zapira_attendance/domain/models/activity_event.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_member.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/core/widgets/attendance_badge.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';
import 'package:zapira_attendance/ui/core/widgets/session_type_style.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';
import 'package:zapira_attendance/ui/features/group/widgets/attendance_roster_widget.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  final _noteCtrl = TextEditingController();
  bool _submittingVote = false;
  bool _noteInitialized = false;
  Set<String>? _selectedSessionIds;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _vote(
    GroupDetailViewModel vm,
    DateTime targetDate,
    AttendanceStatus status,
    List<ClassSession> daySessions,
  ) async {
    setState(() => _submittingVote = true);
    try {
      List<String> attendedIds = const [];
      if (status == AttendanceStatus.attending && daySessions.length > 1) {
        final chosen = _selectedSessionIds ??
            daySessions.map((s) => s.id).toSet();
        if (chosen.isNotEmpty && chosen.length < daySessions.length) {
          attendedIds = chosen.toList();
        }
      }
      await vm.castVote(
        date: targetDate,
        status: status,
        note: _noteCtrl.text.trim(),
        attendedSessionIds: attendedIds,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).voteSaved)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingVote = false);
    }
  }

  Future<void> _nudge(
    GroupDetailViewModel vm,
    GroupMember member,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final res = await vm.nudgeMember(targetUid: member.uid, date: date);
    if (!mounted) return;
    final msg = switch (res) {
      NudgeResult.sent => l10n.nudgeSent(member.displayName),
      NudgeResult.cooldown => l10n.nudgeCooldown,
      NudgeResult.failed => l10n.errorGeneric,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vm = context.watch<GroupDetailViewModel>();
    final appVm = context.watch<AppViewModel>();
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final tomorrow = DateKeyUtils.tomorrow();
    final tomorrowSessions = vm.tomorrowSessions;
    final tomorrowVotes = vm.tomorrowVotes;
    final myVote = vm.myVoteFor(tomorrowVotes);
    final policy = vm.evaluateVotingForDate(tomorrow);
    final rows = vm.buildAttendanceRows(tomorrowVotes);
    final pausedPeriod = vm.activePausedPeriodFor(tomorrow);
    final activities = vm.recentActivities;

    if (!_noteInitialized && myVote != null) {
      if (myVote.note.isNotEmpty) _noteCtrl.text = myVote.note;
      if (myVote.attendedSessionIds.isNotEmpty) {
        _selectedSessionIds = myVote.attendedSessionIds.toSet();
      }
      _noteInitialized = true;
    }

    final activeSelection = _selectedSessionIds ??
        tomorrowSessions.map((s) => s.id).toSet();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!appVm.notificationsAuthorized)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  color: cs.primaryContainer.withValues(alpha: 0.55),
                  child: ListTile(
                    leading: Icon(
                      Icons.notifications_active_rounded,
                      color: cs.primary,
                    ),
                    title: Text(
                      l10n.notificationsPermissionTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(l10n.notificationTimeDesc),
                    trailing: FilledButton(
                      onPressed: () => appVm.requestNotificationsPermission(),
                      child: Text(l10n.enableNotifications),
                    ),
                  ),
                ),
              ),

            if (pausedPeriod != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.projectColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.projectColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.pause_circle_outline_rounded,
                        color: AppTheme.projectColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.pausedBanner(pausedPeriod.label),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.projectColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Hero Card for Tomorrow (only shows voting when tomorrow has classes!)
            if (tomorrowSessions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${l10n.tomorrow} • ${DateKeyUtils.formatReadableDate(tomorrow, locale)}',
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.event_available_rounded,
                          size: 36,
                          color: cs.secondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.dayOffTomorrowTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.dayOffTomorrowSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        cs.primary.withValues(alpha: 0.12),
                        cs.secondary.withValues(alpha: 0.05),
                      ],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                  ),
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.wb_sunny_rounded,
                                  size: 16,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${l10n.tomorrow} • ${DateKeyUtils.formatReadableDate(tomorrow, locale)}',
                                  style: TextStyle(
                                    color: cs.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (myVote != null)
                            AttendanceBadge(status: myVote.status),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.tomorrowVoteTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (tomorrowSessions.length > 1 && policy.canVote) ...[
                        Text(
                          l10n.selectSessionsToAttend,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: tomorrowSessions.map((s) {
                            final color = SessionTypeStyle.colorOf(s.type);
                            final isSelected = activeSelection.contains(s.id);
                            return FilterChip(
                              selected: isSelected,
                              selectedColor: color.withValues(alpha: 0.2),
                              checkmarkColor: color,
                              avatar: Icon(
                                SessionTypeStyle.iconOf(s.type),
                                size: 15,
                                color: color,
                              ),
                              label: Text(
                                '${s.title} (${DateKeyUtils.formatMinutes(s.startMinutes, locale)})',
                                style: TextStyle(
                                  color: isSelected ? color : null,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onSelected: (checked) {
                                final next = Set<String>.from(activeSelection);
                                if (checked) {
                                  next.add(s.id);
                                } else if (next.length > 1) {
                                  next.remove(s.id);
                                }
                                setState(() => _selectedSessionIds = next);
                              },
                            );
                          }).toList(),
                        ),
                      ] else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: tomorrowSessions.map((s) {
                            final color = SessionTypeStyle.colorOf(s.type);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    SessionTypeStyle.iconOf(s.type),
                                    size: 15,
                                    color: color,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${s.title} (${DateKeyUtils.formatMinutes(s.startMinutes, locale)})',
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 18),
                      if (policy.canVote) ...[
                        TextField(
                          controller: _noteCtrl,
                          maxLength: 140,
                          decoration: InputDecoration(
                            labelText: l10n.addOptionalNote,
                            hintText: l10n.noteHint,
                            counterText: '',
                            prefixIcon: const Icon(Icons.edit_note_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.attendedGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                                onPressed: _submittingVote
                                    ? null
                                    : () => _vote(
                                          vm,
                                          tomorrow,
                                          AttendanceStatus.attending,
                                          tomorrowSessions,
                                        ),
                                icon: const Icon(Icons.check_circle_rounded),
                                label: Text(l10n.voteAttending),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.absentRed,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                                onPressed: _submittingVote
                                    ? null
                                    : () => _vote(
                                          vm,
                                          tomorrow,
                                          AttendanceStatus.absent,
                                          tomorrowSessions,
                                        ),
                                icon: const Icon(Icons.cancel_rounded),
                                label: Text(l10n.voteAbsent),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_clock_rounded,
                                color: cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${l10n.votingClosed} — ${l10n.votingNotOpenYet}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              AttendanceRosterWidget(
                rows: rows,
                currentUid: vm.currentUser.uid,
                daySessions: tomorrowSessions,
                onNudge: policy.canVote
                    ? (member) => _nudge(vm, member, tomorrow)
                    : null,
              ),
            ],

            if (activities.isNotEmpty) ...[
              const SizedBox(height: 22),
              _MiniActivityFeedCard(activities: activities.take(6).toList()),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniActivityFeedCard extends StatelessWidget {
  const _MiniActivityFeedCard({required this.activities});

  final List<ActivityEvent> activities;

  String _describe(ActivityEvent e, AppLocalizations l10n) {
    if (e.fromStatus == AttendanceStatus.pending) {
      return e.toStatus == AttendanceStatus.attending
          ? l10n.activityVotedAttending
          : l10n.activityVotedAbsent;
    }
    return e.toStatus == AttendanceStatus.attending
        ? l10n.activityChangedToAttending
        : l10n.activityChangedToAbsent;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, size: 19, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  l10n.recentActivityTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...activities.map((e) {
              final timeText =
                  DateFormat.jm(locale.languageCode).format(e.createdAt);
              final isAttending = e.toStatus == AttendanceStatus.attending;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    MemberAvatar(
                      name: e.displayName,
                      colorIndex: e.avatarColor,
                      radius: 14,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: RichText(
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: theme.textTheme.bodySmall,
                          children: [
                            TextSpan(
                              text: '${e.displayName} ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: _describe(e, l10n),
                              style: TextStyle(
                                color: isAttending
                                    ? AppTheme.attendedGreen
                                    : AppTheme.absentRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
