import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/core/widgets/attendance_badge.dart';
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

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _vote(
    GroupDetailViewModel vm,
    DateTime targetDate,
    AttendanceStatus status,
  ) async {
    setState(() => _submittingVote = true);
    try {
      await vm.castVote(
        date: targetDate,
        status: status,
        note: _noteCtrl.text.trim(),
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

    if (!_noteInitialized && myVote != null && myVote.note.isNotEmpty) {
      _noteCtrl.text = myVote.note;
      _noteInitialized = true;
    }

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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tomorrowSessions.map((s) {
                          final color = s.type == SessionType.lecture
                              ? AppTheme.lectureColor
                              : AppTheme.sectionColor;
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
                                  s.type == SessionType.lecture
                                      ? Icons.menu_book_rounded
                                      : Icons.science_rounded,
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
              // Tomorrow's Attendance Roster (List / Grid toggleable)
              AttendanceRosterWidget(
                rows: rows,
                currentUid: vm.currentUser.uid,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
