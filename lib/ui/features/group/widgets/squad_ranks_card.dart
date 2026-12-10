import 'package:flutter/material.dart';
import 'package:zapira_attendance/domain/utils/rank_calculator.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';

class SquadRanksCard extends StatelessWidget {
  const SquadRanksCard({
    super.key,
    required this.stats,
    required this.currentUid,
    this.termName = '',
  });

  final List<MemberRankStats> stats;
  final String currentUid;
  final String termName;

  Color _tierColor(RankTier tier) => switch (tier) {
        RankTier.bronze => AppTheme.rankBronze,
        RankTier.silver => AppTheme.rankSilver,
        RankTier.gold => AppTheme.rankGold,
        RankTier.platinum => AppTheme.rankPlatinum,
        RankTier.diamond => AppTheme.rankDiamond,
      };

  IconData _tierIcon(RankTier tier) => switch (tier) {
        RankTier.bronze => Icons.shield_outlined,
        RankTier.silver => Icons.shield_rounded,
        RankTier.gold => Icons.workspace_premium_rounded,
        RankTier.platinum => Icons.military_tech_rounded,
        RankTier.diamond => Icons.diamond_rounded,
      };

  String _tierLabel(RankTier tier, AppLocalizations l10n) => switch (tier) {
        RankTier.bronze => l10n.rankBronze,
        RankTier.silver => l10n.rankSilver,
        RankTier.gold => l10n.rankGold,
        RankTier.platinum => l10n.rankPlatinum,
        RankTier.diamond => l10n.rankDiamond,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasDays = stats.isNotEmpty && stats.first.totalClassDays > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.leaderboard_rounded, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.squadRanksTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (termName.isNotEmpty)
                        Text(
                          termName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!hasDays)
              Text(
                l10n.noClassDaysYet,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              )
            else
              ...List.generate(stats.length, (index) {
                final item = stats[index];
                final tierColor = _tierColor(item.rank);
                final pct = item.attendancePercent.round();
                final isMe = item.member.uid == currentUid;

                return Container(
                  margin: EdgeInsets.only(
                    bottom: index == stats.length - 1 ? 0 : 10,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isMe
                        ? cs.primaryContainer.withValues(alpha: 0.35)
                        : cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isMe
                          ? cs.primary.withValues(alpha: 0.4)
                          : cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '#${index + 1}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          MemberAvatar(
                            name: item.member.displayName,
                            colorIndex: item.member.avatarColor,
                            radius: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.member.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (item.currentStreak >= 2) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF97316)
                                              .withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '🔥 ${l10n.streakDays(item.currentStreak)}',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFEA580C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${l10n.attendedOutOf(item.attendedDays, item.totalClassDays)} • $pct%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tierColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: tierColor.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _tierIcon(item.rank),
                                  size: 15,
                                  color: tierColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _tierLabel(item.rank, l10n),
                                  style: TextStyle(
                                    color: tierColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: item.progressToNext,
                          minHeight: 5,
                          backgroundColor: tierColor.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(tierColor),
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
