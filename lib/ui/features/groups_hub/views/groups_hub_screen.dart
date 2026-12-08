import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/data/repositories/group_repository.dart';
import 'package:zapira_attendance/data/services/app_update_service.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/models/join_request.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/core/widgets/app_update_dialog.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';

class GroupsHubScreen extends StatefulWidget {
  const GroupsHubScreen({super.key});

  @override
  State<GroupsHubScreen> createState() => _GroupsHubScreenState();
}

class _GroupsHubScreenState extends State<GroupsHubScreen> {
  static bool _checkedUpdateThisSession = false;

  @override
  void initState() {
    super.initState();
    if (!_checkedUpdateThisSession && !kIsWeb) {
      _checkedUpdateThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdates());
    }
  }

  Future<void> _checkUpdates() async {
    if (!mounted) return;
    final updateService = context.read<AppUpdateService>();
    final release = await updateService.checkForUpdate();
    if (release == null || !mounted) return;
    final currentVersion = await updateService.getCurrentVersion();
    if (!mounted) return;
    await AppUpdateDialog.show(
      context,
      release: release,
      currentVersion: currentVersion,
      updateService: updateService,
    );
  }

  Future<void> _showCreateGroupDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool submitting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.createGroup),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: l10n.groupName,
                      hintText: l10n.groupNameHint,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.groupNameRequired
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: descCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.groupDescription,
                      hintText: l10n.groupDescriptionHint,
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => submitting = true);
                      try {
                        final group = await context
                            .read<AppViewModel>()
                            .createGroup(
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                            );
                        if (!context.mounted) return;
                        Navigator.of(ctx).pop();
                        context.go('/group/${group.id}');
                      } catch (_) {
                        setState(() => submitting = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.errorGeneric)),
                          );
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(l10n.createGroup),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appVm = context.watch<AppViewModel>();
    final guest = appVm.guest;
    final groups = appVm.groups;
    final pendingIds = guest?.pendingGroupIds ?? const [];
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.groups_rounded, color: cs.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Text(l10n.appTitle),
          ],
        ),
        actions: [
          if (guest != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => context.push('/settings'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MemberAvatar(
                        name: guest.displayName,
                        colorIndex: guest.avatarColor,
                        radius: 16,
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Text(
                          guest.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.myGroups,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.appSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.push('/join'),
                            icon: const Icon(Icons.link_rounded),
                            label: Text(l10n.joinGroup),
                          ),
                          FilledButton.icon(
                            onPressed: () => _showCreateGroupDialog(context),
                            icon: const Icon(Icons.add_rounded),
                            label: Text(l10n.createGroup),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (pendingIds.isNotEmpty && guest != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  sliver: SliverToBoxAdapter(
                    child: _PendingRequestsSection(
                      pendingGroupIds: pendingIds,
                      uid: guest.uid,
                    ),
                  ),
                ),
              if (groups.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: cs.primaryContainer.withValues(
                                  alpha: 0.5,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.diversity_3_rounded,
                                size: 48,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              l10n.noGroupsTitle,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.noGroupsSubtitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed: () =>
                                      _showCreateGroupDialog(context),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(l10n.createGroup),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => context.push('/join'),
                                  icon: const Icon(Icons.vpn_key_rounded),
                                  label: Text(l10n.joinGroup),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 460,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 156,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final group = groups[index];
                        return _GroupCard(
                          group: group,
                          isAdmin: guest != null && group.isAdmin(guest.uid),
                          onTap: () {
                            appVm.setActiveGroupId(group.id);
                            context.go('/group/${group.id}');
                          },
                        );
                      },
                      childCount: groups.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.isAdmin,
    required this.onTap,
  });

  final GroupModel group;
  final bool isAdmin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.school_rounded, color: cs.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (group.description.isNotEmpty)
                          Text(
                            group.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isAdmin)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.adminBadge,
                        style: TextStyle(
                          color: cs.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    Icons.people_alt_rounded,
                    size: 17,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${group.memberIds.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.tag_rounded,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    group.inviteCode,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: cs.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingRequestsSection extends StatelessWidget {
  const _PendingRequestsSection({
    required this.pendingGroupIds,
    required this.uid,
  });

  final List<String> pendingGroupIds;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = context.read<GroupRepository>();
    final appVm = context.read<AppViewModel>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.pendingRequests,
          style: theme.textTheme.titleSmall?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ...pendingGroupIds.map(
          (groupId) => StreamBuilder<JoinRequest?>(
            stream: repo.streamMyJoinRequest(groupId, uid),
            builder: (context, snapshot) {
              final req = snapshot.data;
              if (req == null) return const SizedBox.shrink();
              final isRejected = req.status == JoinRequestStatus.rejected;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: isRejected
                      ? cs.error.withValues(alpha: 0.08)
                      : cs.secondaryContainer.withValues(alpha: 0.45),
                  child: ListTile(
                    leading: Icon(
                      isRejected
                          ? Icons.error_outline_rounded
                          : Icons.hourglass_top_rounded,
                      color: isRejected ? cs.error : cs.secondary,
                    ),
                    title: Text(
                      isRejected ? l10n.requestRejected : l10n.waitingApproval,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await repo.cancelJoinRequest(groupId, uid);
                        await appVm.removePendingGroup(groupId);
                      },
                      child: Text(l10n.cancelRequest),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
