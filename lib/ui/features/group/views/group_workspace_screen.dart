import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/data/repositories/group_repository.dart';
import 'package:zapira_attendance/data/services/notification_service.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';
import 'admin_tab.dart';
import 'calendar_tab.dart';
import 'members_tab.dart';
import 'overview_tab.dart';

class GroupWorkspaceScreen extends StatelessWidget {
  const GroupWorkspaceScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final appVm = context.watch<AppViewModel>();
    final guest = appVm.guest;
    if (guest == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ChangeNotifierProvider<GroupDetailViewModel>(
      key: ValueKey('group_$groupId'),
      create: (ctx) => GroupDetailViewModel(
        groupId: groupId,
        currentUser: guest,
        repository: ctx.read<GroupRepository>(),
        notificationService: ctx.read<NotificationService>(),
        localeCode: appVm.locale.languageCode,
      ),
      child: const _GroupWorkspaceBody(),
    );
  }
}

class _GroupWorkspaceBody extends StatefulWidget {
  const _GroupWorkspaceBody();

  @override
  State<_GroupWorkspaceBody> createState() => _GroupWorkspaceBodyState();
}

class _GroupWorkspaceBodyState extends State<_GroupWorkspaceBody> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vm = context.watch<GroupDetailViewModel>();
    final group = vm.group;

    if (vm.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (group == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.go('/groups'),
          ),
        ),
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/groups'),
            child: Text(l10n.myGroups),
          ),
        ),
      );
    }

    final isAdmin = vm.isAdmin;
    final pendingReqCount = vm.joinRequests.length;

    final tabs = <Widget>[
      const OverviewTab(),
      const CalendarTab(),
      const MembersTab(),
      if (isAdmin) const AdminTab(),
    ];

    final clampedIndex = _selectedIndex.clamp(0, tabs.length - 1);

    final navDestinations = <_NavSpec>[
      _NavSpec(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: l10n.tabOverview,
      ),
      _NavSpec(
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: l10n.tabCalendar,
      ),
      _NavSpec(
        icon: Icons.groups_outlined,
        selectedIcon: Icons.groups_rounded,
        label: l10n.tabMembers,
        badgeCount: isAdmin ? pendingReqCount : 0,
      ),
      if (isAdmin)
        _NavSpec(
          icon: Icons.admin_panel_settings_outlined,
          selectedIcon: Icons.admin_panel_settings_rounded,
          label: l10n.tabAdmin,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: l10n.switchGroup,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.go('/groups'),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (group.description.isNotEmpty)
                  Text(
                    group.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.settingsTitle,
                icon: const Icon(Icons.settings_rounded),
                onPressed: () => context.push('/settings'),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      extended: constraints.maxWidth >= 1060,
                      selectedIndex: clampedIndex,
                      onDestinationSelected: (i) =>
                          setState(() => _selectedIndex = i),
                      labelType: constraints.maxWidth >= 1060
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      destinations: navDestinations.map((d) {
                        return NavigationRailDestination(
                          icon: _BadgedIcon(
                            icon: d.icon,
                            badgeCount: d.badgeCount,
                          ),
                          selectedIcon: _BadgedIcon(
                            icon: d.selectedIcon,
                            badgeCount: d.badgeCount,
                          ),
                          label: Text(d.label),
                        );
                      }).toList(),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: IndexedStack(
                        index: clampedIndex,
                        children: tabs,
                      ),
                    ),
                  ],
                )
              : IndexedStack(index: clampedIndex, children: tabs),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: clampedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  destinations: navDestinations.map((d) {
                    return NavigationDestination(
                      icon: _BadgedIcon(
                        icon: d.icon,
                        badgeCount: d.badgeCount,
                      ),
                      selectedIcon: _BadgedIcon(
                        icon: d.selectedIcon,
                        badgeCount: d.badgeCount,
                      ),
                      label: d.label,
                    );
                  }).toList(),
                ),
        );
      },
    );
  }
}

class _NavSpec {
  const _NavSpec({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

class _BadgedIcon extends StatelessWidget {
  const _BadgedIcon({required this.icon, required this.badgeCount});

  final IconData icon;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    if (badgeCount <= 0) return Icon(icon);
    return Badge(
      label: Text('$badgeCount'),
      child: Icon(icon),
    );
  }
}
