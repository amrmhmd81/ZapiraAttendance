import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/features/group/view_models/group_detail_view_model.dart';
import 'package:zapira_attendance/ui/features/group/widgets/session_editor_dialog.dart';

class AdminTab extends StatefulWidget {
  const AdminTab({super.key});

  @override
  State<AdminTab> createState() => _AdminTabState();
}

class _AdminTabState extends State<AdminTab> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _loadedGroupId;

  late int _notifHour;
  late int _notifMinute;
  late VotingWindowMode _votingMode;
  late int _votingValue;
  late int _cutoffHour;
  late int _cutoffMinute;
  bool _savingSettings = false;
  bool _sendingReminder = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _syncFromGroup(GroupModel g) {
    if (_loadedGroupId == g.id) return;
    _loadedGroupId = g.id;
    _nameCtrl.text = g.name;
    _descCtrl.text = g.description;
    _notifHour = g.notificationHour;
    _notifMinute = g.notificationMinute;
    _votingMode = g.votingWindowMode;
    _votingValue = g.votingWindowValue;
    _cutoffHour = g.votingCutoffHour;
    _cutoffMinute = g.votingCutoffMinute;
  }

  String _weekdayLabel(AppLocalizations l10n, int? weekday) => switch (weekday) {
        DateTime.saturday => l10n.sat,
        DateTime.sunday => l10n.sun,
        DateTime.monday => l10n.mon,
        DateTime.tuesday => l10n.tue,
        DateTime.wednesday => l10n.wed,
        DateTime.thursday => l10n.thu,
        DateTime.friday => l10n.fri,
        _ => '',
      };

  Future<void> _openSessionDialog(
    BuildContext context,
    GroupDetailViewModel vm, {
    ClassSession? existing,
  }) async {
    final result = await showDialog<ClassSession>(
      context: context,
      builder: (_) => SessionEditorDialog(
        createdBy: vm.currentUser.uid,
        existing: existing,
      ),
    );
    if (result == null) return;
    if (existing == null) {
      await vm.addSession(result);
    } else {
      await vm.updateSession(result);
    }
  }

  Future<void> _saveSettings(GroupDetailViewModel vm, GroupModel group) async {
    final l10n = AppLocalizations.of(context);
    if (_nameCtrl.text.trim().isEmpty) return;

    setState(() => _savingSettings = true);
    try {
      final updated = group.copyWith(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        notificationHour: _notifHour,
        notificationMinute: _notifMinute,
        timezoneOffsetMinutes:
            DateTime.now().timeZoneOffset.inMinutes.clamp(-720, 840),
        votingWindowMode: _votingMode,
        votingWindowValue: _votingValue,
        votingCutoffHour: _cutoffHour,
        votingCutoffMinute: _cutoffMinute,
      );
      await vm.updateSettings(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.save)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSettings = false);
    }
  }

  Future<void> _sendReminderNow(
    GroupDetailViewModel vm,
    GroupModel group,
  ) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _sendingReminder = true);
    try {
      await vm.sendReminderNow(
        title: '${l10n.appTitle} • ${group.name}',
        body: l10n.tomorrowVoteTitle,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.reminderSentSuccess)),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingReminder = false);
    }
  }

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    GroupDetailViewModel vm,
    GroupModel group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteGroup),
        content: Text(l10n.deleteGroupConfirm(group.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.absentRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.deleteGroup();
      if (context.mounted) context.go('/groups');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final vm = context.watch<GroupDetailViewModel>();
    final group = vm.group;
    if (group == null) return const SizedBox.shrink();

    _syncFromGroup(group);

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sessions = vm.sessions;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 1. Lectures & Sections Schedule Management
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.scheduleManagement,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openSessionDialog(context, vm),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.addSession),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    l10n.noSessionsYet,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ...sessions.map((s) {
                final color = s.type == SessionType.lecture
                    ? AppTheme.lectureColor
                    : AppTheme.sectionColor;
                final whenText = s.isRecurring
                    ? '${l10n.weekly} • ${_weekdayLabel(l10n, s.weekday)}'
                    : '${l10n.oneTime} • ${s.dateKey ?? ''}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          s.type == SessionType.lecture
                              ? Icons.menu_book_rounded
                              : Icons.science_rounded,
                          color: color,
                        ),
                      ),
                      title: Text(
                        s.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '$whenText • ${DateKeyUtils.formatMinutes(s.startMinutes, locale)} - ${DateKeyUtils.formatMinutes(s.endMinutes, locale)}'
                        '${s.location.isNotEmpty ? ' • ${s.location}' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.editSession,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openSessionDialog(
                              context,
                              vm,
                              existing: s,
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.deleteSession,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppTheme.absentRed,
                            ),
                            onPressed: () => vm.deleteSession(s.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 22),

            // 2. Notification Time + Voting Rules + Group Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.notificationSettings,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.notificationTimeDesc,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                hour: _notifHour,
                                minute: _notifMinute,
                              ),
                            );
                            if (picked != null) {
                              setState(() {
                                _notifHour = picked.hour;
                                _notifMinute = picked.minute;
                              });
                            }
                          },
                          icon: const Icon(Icons.notifications_active_rounded),
                          label: Text(
                            DateKeyUtils.formatHourMinute(
                              _notifHour,
                              _notifMinute,
                              locale,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed:
                              (_sendingReminder || vm.tomorrowSessions.isEmpty)
                                  ? null
                                  : () => _sendReminderNow(vm, group),
                          icon: _sendingReminder
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(l10n.sendReminderNow),
                        ),
                      ],
                    ),
                    if (vm.tomorrowSessions.isEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.noReminderNoClasses,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const Divider(),
                    const SizedBox(height: 18),
                    Text(
                      l10n.votingRulesTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<VotingWindowMode>(
                      initialValue: _votingMode,
                      decoration: InputDecoration(
                        labelText: l10n.votingRulesTitle,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: VotingWindowMode.dayBefore,
                          child: Text(l10n.votingModeDayBefore),
                        ),
                        DropdownMenuItem(
                          value: VotingWindowMode.daysBefore,
                          child: Text(l10n.votingModeDaysBefore),
                        ),
                        DropdownMenuItem(
                          value: VotingWindowMode.hoursBefore,
                          child: Text(l10n.votingModeHoursBefore),
                        ),
                        DropdownMenuItem(
                          value: VotingWindowMode.alwaysOpen,
                          child: Text(l10n.votingModeAlwaysOpen),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode == null) return;
                        setState(() {
                          _votingMode = mode;
                          if (mode == VotingWindowMode.hoursBefore &&
                              _votingValue < 1) {
                            _votingValue = 12;
                          } else if (mode == VotingWindowMode.daysBefore &&
                              _votingValue < 1) {
                            _votingValue = 2;
                          }
                        });
                      },
                    ),
                    if (_votingMode == VotingWindowMode.daysBefore ||
                        _votingMode == VotingWindowMode.hoursBefore) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.votingWindowValueLabel,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _votingValue > 1
                                ? () => setState(() => _votingValue--)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$_votingValue',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: () => setState(() => _votingValue++),
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ],
                    if (_votingMode == VotingWindowMode.dayBefore ||
                        _votingMode == VotingWindowMode.daysBefore) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.votingCutoffTime,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: _cutoffHour,
                                  minute: _cutoffMinute,
                                ),
                              );
                              if (picked != null) {
                                setState(() {
                                  _cutoffHour = picked.hour;
                                  _cutoffMinute = picked.minute;
                                });
                              }
                            },
                            icon: const Icon(Icons.timer_off_outlined),
                            label: Text(
                              DateKeyUtils.formatHourMinute(
                                _cutoffHour,
                                _cutoffMinute,
                                locale,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    const Divider(),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(labelText: l10n.groupName),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: l10n.groupDescription,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _savingSettings
                          ? null
                          : () => _saveSettings(vm, group),
                      icon: _savingSettings
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(l10n.save),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.absentRed,
                side: BorderSide(
                  color: AppTheme.absentRed.withValues(alpha: 0.5),
                ),
              ),
              onPressed: () => _confirmDeleteGroup(context, vm, group),
              icon: const Icon(Icons.delete_forever_rounded),
              label: Text(l10n.deleteGroup),
            ),
          ],
        ),
      ),
    );
  }
}
