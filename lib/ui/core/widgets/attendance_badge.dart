import 'package:flutter/material.dart';
import '../../../domain/models/attendance_vote.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';

/// Rounded status badge displaying "حضر" (green box) / "محضرش" (red box)
/// or "لم يصوت" (neutral box) according to [status].
class AttendanceBadge extends StatelessWidget {
  const AttendanceBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final AttendanceStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    late final Color bgColor;
    late final Color fgColor;
    late final Color borderColor;
    late final IconData icon;
    late final String label;

    switch (status) {
      case AttendanceStatus.attending:
        bgColor = isDark
            ? AppTheme.attendedGreenDark.withValues(alpha: 0.22)
            : AppTheme.attendedGreen;
        fgColor = isDark ? const Color(0xFF86EFAC) : Colors.white;
        borderColor = isDark
            ? AppTheme.attendedGreenDark.withValues(alpha: 0.65)
            : AppTheme.attendedGreen;
        icon = Icons.check_circle_rounded;
        label = l10n.badgeAttended;
      case AttendanceStatus.absent:
        bgColor = isDark
            ? AppTheme.absentRedDark.withValues(alpha: 0.22)
            : AppTheme.absentRed;
        fgColor = isDark ? const Color(0xFFFCA5A5) : Colors.white;
        borderColor = isDark
            ? AppTheme.absentRedDark.withValues(alpha: 0.65)
            : AppTheme.absentRed;
        icon = Icons.cancel_rounded;
        label = l10n.badgeAbsent;
      case AttendanceStatus.pending:
        bgColor = isDark
            ? Colors.white.withValues(alpha: 0.07)
            : const Color(0xFFF1F5F9);
        fgColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
        borderColor = isDark
            ? const Color(0xFF334155)
            : const Color(0xFFCBD5E1);
        icon = Icons.schedule_rounded;
        label = l10n.badgePending;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 16, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
