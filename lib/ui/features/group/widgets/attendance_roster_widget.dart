import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/domain/models/attendance_vote.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_member.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/core/widgets/attendance_badge.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';

/// Displays squad attendance for a specific day with a persistent List / Grid
/// view switcher, per-session attendance chips, optional Nudge button for
/// non-voters, and rounded green ("حضر") / red ("محضرش") badges.
class AttendanceRosterWidget extends StatelessWidget {
  const AttendanceRosterWidget({
    super.key,
    required this.rows,
    required this.currentUid,
    this.daySessions = const [],
    this.onNudge,
  });

  final List<MemberAttendanceRow> rows;
  final String currentUid;
  final List<ClassSession> daySessions;
  final Future<void> Function(GroupMember member)? onNudge;

  String? _sessionSummary(
    MemberAttendanceRow row,
    AppLocalizations l10n,
  ) {
    if (row.status != AttendanceStatus.attending || daySessions.length <= 1) {
      return null;
    }
    if (row.attendedSessionIds.isEmpty ||
        row.attendedSessionIds.length >= daySessions.length) {
      return null;
    }
    final titles = daySessions
        .where((s) => row.attendedSessionIds.contains(s.id))
        .map((s) => s.title)
        .toList();
    if (titles.isEmpty) return null;
    if (titles.length <= 2) return titles.join(' • ');
    return l10n.attendingSessionsCount(titles.length, daySessions.length);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appVm = context.watch<AppViewModel>();
    final isGrid = appVm.isGridView;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final attendingCount =
        rows.where((r) => r.status == AttendanceStatus.attending).length;
    final absentCount =
        rows.where((r) => r.status == AttendanceStatus.absent).length;
    final pendingCount =
        rows.where((r) => r.status == AttendanceStatus.pending).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.attendanceListTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.view_list_rounded, size: 18),
                  tooltip: l10n.listViewTooltip,
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.grid_view_rounded, size: 18),
                  tooltip: l10n.gridViewTooltip,
                ),
              ],
              selected: {isGrid},
              onSelectionChanged: (set) => appVm.setGridView(set.first),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatPill(
              label: l10n.attendingCount(attendingCount),
              color: AppTheme.attendedGreen,
              icon: Icons.check_circle_rounded,
            ),
            _StatPill(
              label: l10n.absentCount(absentCount),
              color: AppTheme.absentRed,
              icon: Icons.cancel_rounded,
            ),
            _StatPill(
              label: l10n.pendingCount(pendingCount),
              color: AppTheme.pendingSlate,
              icon: Icons.schedule_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  l10n.membersTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else if (isGrid)
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 680
                  ? 3
                  : (constraints.maxWidth >= 340 ? 2 : 1);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 186,
                ),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final isMe = row.member.uid == currentUid;
                  return _GridMemberCard(
                    row: row,
                    isMe: isMe,
                    sessionSummary: _sessionSummary(row, l10n),
                    onNudge: (!isMe &&
                            row.status == AttendanceStatus.pending &&
                            onNudge != null)
                        ? () => onNudge!(row.member)
                        : null,
                  );
                },
              );
            },
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final row = rows[index];
              final isMe = row.member.uid == currentUid;
              return _ListMemberCard(
                row: row,
                isMe: isMe,
                sessionSummary: _sessionSummary(row, l10n),
                onNudge: (!isMe &&
                        row.status == AttendanceStatus.pending &&
                        onNudge != null)
                    ? () => onNudge!(row.member)
                    : null,
              );
            },
          ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListMemberCard extends StatelessWidget {
  const _ListMemberCard({
    required this.row,
    required this.isMe,
    this.sessionSummary,
    this.onNudge,
  });

  final MemberAttendanceRow row;
  final bool isMe;
  final String? sessionSummary;
  final VoidCallback? onNudge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            MemberAvatar(
              name: row.member.displayName,
              colorIndex: row.member.avatarColor,
              radius: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          row.member.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.youBadge,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (sessionSummary != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      sessionSummary!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (row.note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      row.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onNudge != null) ...[
              IconButton.filledTonal(
                tooltip: l10n.nudgeButton,
                visualDensity: VisualDensity.compact,
                onPressed: onNudge,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
              ),
              const SizedBox(width: 6),
            ],
            AttendanceBadge(status: row.status),
          ],
        ),
      ),
    );
  }
}

class _GridMemberCard extends StatelessWidget {
  const _GridMemberCard({
    required this.row,
    required this.isMe,
    this.sessionSummary,
    this.onNudge,
  });

  final MemberAttendanceRow row;
  final bool isMe;
  final String? sessionSummary;
  final VoidCallback? onNudge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            MemberAvatar(
              name: row.member.displayName,
              colorIndex: row.member.avatarColor,
              radius: 22,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    row.member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Text(
                    '(${l10n.youBadge})',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
            if (sessionSummary != null) ...[
              const SizedBox(height: 3),
              Text(
                sessionSummary!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else if (row.note.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                row.note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AttendanceBadge(status: row.status, compact: true),
                if (onNudge != null) ...[
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    tooltip: l10n.nudgeButton,
                    visualDensity: VisualDensity.compact,
                    onPressed: onNudge,
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
