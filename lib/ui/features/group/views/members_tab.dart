import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zapira_attendance/domain/models/group_member.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/models/join_request.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';
import 'package:zapira_attendance/ui/features/group/widgets/squad_ranks_card.dart';

class MembersTab extends StatelessWidget {
  const MembersTab({super.key});

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).copiedToClipboard),
        ),
      );
    }
  }

  Future<void> _confirmKick(
    BuildContext context,
    GroupDetailViewModel vm,
    GroupMember member,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.kickMember),
        content: Text(l10n.kickMemberConfirm(member.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.absentRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.kickMember),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.kickMember(member.uid);
    }
  }

  Future<void> _confirmLeave(
    BuildContext context,
    GroupDetailViewModel vm,
    GroupModel group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.leaveGroup),
        content: Text(l10n.leaveGroupConfirm(group.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.absentRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.leaveGroup),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.leaveGroup();
      if (context.mounted) context.go('/groups');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vm = context.watch<GroupDetailViewModel>();
    final group = vm.group;
    if (group == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final members = vm.members;
    final requests = vm.joinRequests;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Invite Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.link_rounded, color: cs.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.shareInvite,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (vm.isAdmin)
                          TextButton.icon(
                            onPressed: () => vm.regenerateInviteCode(),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(l10n.regenerateCode),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  group.inviteCode,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 3,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  group.inviteLink,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            SharePlus.instance.share(
                              ShareParams(
                                text: l10n.inviteShareMessage(
                                  group.name,
                                  group.inviteCode,
                                  group.inviteLink,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: Text(l10n.shareInvite),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _copy(context, group.inviteCode),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: Text(l10n.copyCode),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _copy(context, group.inviteLink),
                          icon: const Icon(Icons.link_rounded, size: 18),
                          label: Text(l10n.copyLink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Squad Attendance Ranks (Bronze -> Diamond)
            const SizedBox(height: 22),
            SquadRanksCard(
              stats: vm.rankStats,
              currentUid: vm.currentUser.uid,
              termName: group.termName,
            ),

            // Join Requests (Admin Only)
            if (vm.isAdmin) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Text(
                    l10n.joinRequestsTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (requests.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Badge(
                      label: Text('${requests.length}'),
                      backgroundColor: cs.primary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              if (requests.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      l10n.noJoinRequests,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ...requests.map(
                  (req) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _JoinRequestCard(
                      request: req,
                      onApprove: () => vm.approveRequest(req),
                      onReject: () => vm.rejectRequest(req.uid),
                    ),
                  ),
                ),
            ],

            // Approved Members List
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  '${l10n.membersTitle} (${members.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...members.map((member) {
              final isMe = member.uid == vm.currentUser.uid;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: MemberAvatar(
                      name: member.displayName,
                      colorIndex: member.avatarColor,
                      radius: 22,
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.displayName,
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
                                fontSize: 11,
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      member.isAdmin ? l10n.adminBadge : l10n.memberBadge,
                      style: TextStyle(
                        color:
                            member.isAdmin ? cs.primary : cs.onSurfaceVariant,
                        fontWeight:
                            member.isAdmin ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    trailing: member.isAdmin
                        ? Icon(
                            Icons.workspace_premium_rounded,
                            color: cs.primary,
                          )
                        : (vm.isAdmin && !isMe)
                            ? OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.absentRed,
                                  side: BorderSide(
                                    color: AppTheme.absentRed
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                onPressed: () =>
                                    _confirmKick(context, vm, member),
                                icon: const Icon(
                                  Icons.person_remove_rounded,
                                  size: 16,
                                ),
                                label: Text(l10n.kickMember),
                              )
                            : null,
                  ),
                ),
              );
            }),

            if (!vm.isAdmin) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.absentRed,
                  side: BorderSide(
                    color: AppTheme.absentRed.withValues(alpha: 0.5),
                  ),
                ),
                onPressed: () => _confirmLeave(context, vm, group),
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.leaveGroup),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _JoinRequestCard extends StatelessWidget {
  const _JoinRequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final JoinRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      color: cs.primaryContainer.withValues(alpha: 0.25),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MemberAvatar(
                  name: request.displayName,
                  colorIndex: request.avatarColor,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.displayName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (request.message.isNotEmpty)
                        Text(
                          request.message,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.attendedGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onApprove,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(l10n.approve),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.absentRed,
                      side: BorderSide(
                        color: AppTheme.absentRed.withValues(alpha: 0.5),
                      ),
                    ),
                    onPressed: onReject,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: Text(l10n.reject),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
