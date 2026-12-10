import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:zapira_attendance/data/services/push_api_service.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_member.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/widgets/session_type_style.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';
import 'package:zapira_attendance/ui/features/group/widgets/attendance_roster_widget.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late DateTime _focusedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _focusedDay = DateKeyUtils.tomorrow();
  }

  Color? _dayHighlightColor(List<ClassSession> daySessions) {
    if (daySessions.isEmpty) return null;
    final types = daySessions.map((s) => s.type).toSet();
    if (types.contains(SessionType.finalExam)) return AppTheme.finalExamColor;
    if (types.contains(SessionType.midterm)) return AppTheme.midtermColor;
    if (types.contains(SessionType.project)) return AppTheme.projectColor;
    if (types.length > 1) return AppTheme.bothSessionsColor;
    return SessionTypeStyle.colorOf(types.first);
  }

  Future<void> _confirmCancelForDay(
    BuildContext context,
    GroupDetailViewModel vm,
    ClassSession session,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final dateStr = DateKeyUtils.formatReadableDate(date, locale);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cancelForThisDay),
        content: Text(l10n.cancelSessionDayConfirm(session.title, dateStr)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.absentRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.cancelSessionForDate(session, date);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.sessionCancelledForDay)),
        );
      }
    }
  }

  Future<void> _nudge(
    BuildContext context,
    GroupDetailViewModel vm,
    GroupMember member,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final res = await vm.nudgeMember(targetUid: member.uid, date: date);
    if (!context.mounted) return;
    final msg = switch (res) {
      NudgeResult.sent => l10n.nudgeSent(member.displayName),
      NudgeResult.cooldown => l10n.nudgeCooldown,
      NudgeResult.failed => l10n.errorGeneric,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupDetailViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final calendarPane = _buildCalendarCard(context, vm);
        final detailPane = _buildSelectedDayDetails(context, vm);

        if (isWide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 440,
                      child: SingleChildScrollView(child: calendarPane),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: SingleChildScrollView(child: detailPane),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            calendarPane,
            const SizedBox(height: 18),
            detailPane,
          ],
        );
      },
    );
  }

  Widget _buildCalendarCard(BuildContext context, GroupDetailViewModel vm) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final now = DateTime.now();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TableCalendar<ClassSession>(
              locale: locale.languageCode,
              firstDay: DateTime(now.year - 1, 1, 1),
              lastDay: DateTime(now.year + 2, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              startingDayOfWeek: StartingDayOfWeek.saturday,
              selectedDayPredicate: (day) => isSameDay(day, vm.selectedDate),
              eventLoader: (day) => vm.sessionsForDate(day),
              onFormatChanged: (format) =>
                  setState(() => _calendarFormat = format),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() => _focusedDay = focusedDay);
                vm.selectDate(selectedDay);
              },
              onPageChanged: (focusedDay) => _focusedDay = focusedDay,
              headerStyle: HeaderStyle(
                titleCentered: true,
                formatButtonVisible: true,
                formatButtonDecoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                formatButtonTextStyle: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                titleTextStyle: theme.textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              calendarBuilders: CalendarBuilders<ClassSession>(
                defaultBuilder: (context, day, focusedDay) {
                  final sessions = vm.sessionsForDate(day);
                  final highlight = _dayHighlightColor(sessions);
                  if (highlight == null) return null;
                  return _CalendarDayCell(
                    day: day,
                    bgColor: highlight.withValues(alpha: 0.16),
                    borderColor: highlight.withValues(alpha: 0.5),
                    textColor: theme.colorScheme.onSurface,
                    dotColor: highlight,
                  );
                },
                todayBuilder: (context, day, focusedDay) {
                  final sessions = vm.sessionsForDate(day);
                  final highlight = _dayHighlightColor(sessions);
                  return _CalendarDayCell(
                    day: day,
                    bgColor: (highlight ?? cs.primary).withValues(alpha: 0.2),
                    borderColor: cs.primary,
                    textColor: cs.primary,
                    dotColor: highlight,
                    isBold: true,
                  );
                },
                selectedBuilder: (context, day, focusedDay) {
                  final sessions = vm.sessionsForDate(day);
                  final highlight = _dayHighlightColor(sessions);
                  return _CalendarDayCell(
                    day: day,
                    bgColor: highlight ?? cs.primary,
                    borderColor: highlight ?? cs.primary,
                    textColor: Colors.white,
                    dotColor: Colors.white,
                    isBold: true,
                  );
                },
                markerBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _LegendItem(
                  color: AppTheme.lectureColor,
                  label: l10n.lectureDayLegend,
                ),
                _LegendItem(
                  color: AppTheme.sectionColor,
                  label: l10n.sectionDayLegend,
                ),
                _LegendItem(
                  color: AppTheme.projectColor,
                  label: l10n.projectDiscussion,
                ),
                _LegendItem(
                  color: AppTheme.midtermColor,
                  label: l10n.midtermExam,
                ),
                _LegendItem(
                  color: AppTheme.finalExamColor,
                  label: l10n.finalExam,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedDayDetails(
    BuildContext context,
    GroupDetailViewModel vm,
  ) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final selected = vm.selectedDate;
    final sessions = vm.selectedDateSessions;
    final votes = vm.selectedDayVotes;
    final myVote = vm.myVoteFor(votes);
    final policy = vm.evaluateVotingForDate(selected);
    final rows = vm.buildAttendanceRows(votes);
    final paused = vm.activePausedPeriodFor(selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (paused != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.pausedBanner(paused.label),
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.selectedDaySessions(
                    DateKeyUtils.formatReadableDate(selected, locale),
                  ),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (sessions.isEmpty)
                  Text(
                    l10n.noSessionsOnDay,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  )
                else
                  ...sessions.map((s) {
                    final color = SessionTypeStyle.colorOf(s.type);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              SessionTypeStyle.iconOf(s.type),
                              color: color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${DateKeyUtils.formatMinutes(s.startMinutes, locale)} - ${DateKeyUtils.formatMinutes(s.endMinutes, locale)}'
                                  '${s.location.isNotEmpty ? ' • ${s.location}' : ''}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              SessionTypeStyle.labelOf(s.type, l10n),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (vm.isAdmin) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: l10n.cancelForThisDay,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.event_busy_rounded,
                                size: 20,
                                color: AppTheme.absentRed,
                              ),
                              onPressed: () => _confirmCancelForDay(
                                context,
                                vm,
                                s,
                                selected,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                if (policy.canVote) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.attendedGreen,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            await vm.castVote(
                              date: selected,
                              status: AttendanceStatus.attending,
                              note: myVote?.note ?? '',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.voteSaved)),
                              );
                            }
                          },
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: Text(l10n.badgeAttended),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.absentRed,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            await vm.castVote(
                              date: selected,
                              status: AttendanceStatus.absent,
                              note: myVote?.note ?? '',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.voteSaved)),
                              );
                            }
                          },
                          icon: const Icon(Icons.cancel_rounded, size: 18),
                          label: Text(l10n.badgeAbsent),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (sessions.isNotEmpty) ...[
          const SizedBox(height: 18),
          AttendanceRosterWidget(
            rows: rows,
            currentUid: vm.currentUser.uid,
            daySessions: sessions,
            onNudge: policy.canVote
                ? (member) => _nudge(context, vm, member, selected)
                : null,
          ),
        ],
      ],
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
    this.dotColor,
    this.isBold = false,
  });

  final DateTime day;
  final Color bgColor;
  final Color borderColor;
  final Color textColor;
  final Color? dotColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: TextStyle(
              color: textColor,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          if (dotColor != null) ...[
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
