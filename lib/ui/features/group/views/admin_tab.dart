import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/models/group_model.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/widgets/session_type_style.dart';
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
  final _termNameCtrl = TextEditingController();
  String? _loadedGroupId;

  late int _notifHour;
  late int _notifMinute;
  late VotingWindowMode _votingMode;
  late int _votingValue;
  late int _cutoffHour;
  late int _cutoffMinute;
  String? _termStartDateKey;
  String? _termEndDateKey;
  List<PausedPeriod> _pausedPeriods = [];

  bool _savingSettings = false;
  bool _sendingReminder = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _termNameCtrl.dispose();
    super.dispose();
  }

  void _syncFromGroup(GroupModel g) {
    if (_loadedGroupId == g.id) return;
    _loadedGroupId = g.id;
    _nameCtrl.text = g.name;
    _descCtrl.text = g.description;
    _termNameCtrl.text = g.termName;
    _notifHour = g.notificationHour;
    _notifMinute = g.notificationMinute;
    _votingMode = g.votingWindowMode;
    _votingValue = g.votingWindowValue;
    _cutoffHour = g.votingCutoffHour;
    _cutoffMinute = g.votingCutoffMinute;
    _termStartDateKey = g.termStartDateKey;
    _termEndDateKey = g.termEndDateKey;
    _pausedPeriods = List<PausedPeriod>.from(g.pausedPeriods);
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

  Future<void> _pickTermDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_termStartDateKey != null
            ? DateKeyUtils.fromDateKey(_termStartDateKey!)
            : now)
        : (_termEndDateKey != null
            ? DateKeyUtils.fromDateKey(_termEndDateKey!)
            : now.add(const Duration(days: 90)));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    final key = DateKeyUtils.toDateKey(picked);
    setState(() {
      if (isStart) {
        _termStartDateKey = key;
        if (_termEndDateKey != null && _termEndDateKey!.compareTo(key) < 0) {
          _termEndDateKey = key;
        }
      } else {
        _termEndDateKey = key;
        if (_termStartDateKey != null &&
            _termStartDateKey!.compareTo(key) > 0) {
          _termStartDateKey = key;
        }
      }
    });
  }

  Future<void> _addPausedPeriodDialog() async {
    final l10n = AppLocalizations.of(context);
    final labelCtrl = TextEditingController();
    final now = DateTime.now();
    DateTimeRange range = DateTimeRange(
      start: DateKeyUtils.dateOnly(now),
      end: DateKeyUtils.dateOnly(now.add(const Duration(days: 7))),
    );

    final created = await showDialog<PausedPeriod>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.addPausedPeriod),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: labelCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.pausePeriodLabel,
                    hintText: l10n.pausePeriodHint,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDateRangePicker(
                      context: ctx,
                      initialDateRange: range,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 2),
                    );
                    if (picked != null) {
                      setDialogState(() => range = picked);
                    }
                  },
                  icon: const Icon(Icons.date_range_rounded),
                  label: Text(
                    '${DateKeyUtils.toDateKey(range.start)} → ${DateKeyUtils.toDateKey(range.end)}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final label = labelCtrl.text.trim().isEmpty
                    ? l10n.pausedPeriodsTitle
                    : labelCtrl.text.trim();
                Navigator.of(ctx).pop(
                  PausedPeriod(
                    id: const Uuid().v4(),
                    label: label,
                    startDateKey: DateKeyUtils.toDateKey(range.start),
                    endDateKey: DateKeyUtils.toDateKey(range.end),
                  ),
                );
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    labelCtrl.dispose();

    if (created != null) {
      setState(() {
        _pausedPeriods = [..._pausedPeriods, created].take(20).toList();
      });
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
        termName: _termNameCtrl.text.trim(),
        termStartDateKey: _termStartDateKey,
        clearTermStart: _termStartDateKey == null,
        termEndDateKey: _termEndDateKey,
        clearTermEnd: _termEndDateKey == null,
        pausedPeriods: _pausedPeriods,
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
            // 1. Lectures, Sections & Special Events Schedule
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
                final color = SessionTypeStyle.colorOf(s.type);
                final whenText = s.isRecurring
                    ? '${l10n.weekly} • ${_weekdayLabel(l10n, s.weekday)}'
                    : '${l10n.oneTime} • ${s.dateKey ?? ''}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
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
                              SessionTypeStyle.iconOf(s.type),
                              color: color,
                            ),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  s.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  SessionTypeStyle.labelOf(s.type, l10n),
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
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
                        if (s.excludedDates.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${l10n.cancelledDatesTitle}:',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                                ...s.excludedDates.map(
                                  (dateKey) => InputChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      dateKey,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    deleteButtonTooltipMessage:
                                        l10n.restoreDate,
                                    onDeleted: () =>
                                        vm.restoreSessionDate(s, dateKey),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 22),

            // 2. Semester, Paused Periods, Notifications, Voting Rules, Group Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Semester & Term Phases
                    Row(
                      children: [
                        Icon(Icons.calendar_view_month_rounded,
                            color: cs.primary),
                        const SizedBox(width: 8),
                        Text(
                          l10n.termSettingsTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _termNameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.termNameLabel,
                        hintText: l10n.termNameHint,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _pickTermDate(isStart: true),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(
                            '${l10n.termStartDate}: ${_termStartDateKey ?? l10n.notSet}',
                          ),
                        ),
                        if (_termStartDateKey != null)
                          IconButton(
                            tooltip: l10n.cancel,
                            onPressed: () =>
                                setState(() => _termStartDateKey = null),
                            icon: const Icon(Icons.clear_rounded, size: 18),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => _pickTermDate(isStart: false),
                          icon: const Icon(Icons.stop_rounded, size: 18),
                          label: Text(
                            '${l10n.termEndDate}: ${_termEndDateKey ?? l10n.notSet}',
                          ),
                        ),
                        if (_termEndDateKey != null)
                          IconButton(
                            tooltip: l10n.cancel,
                            onPressed: () =>
                                setState(() => _termEndDateKey = null),
                            icon: const Icon(Icons.clear_rounded, size: 18),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.pausedPeriodsTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.pausedPeriodsDesc,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: _addPausedPeriodDialog,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.addPausedPeriod),
                        ),
                      ],
                    ),
                    if (_pausedPeriods.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ..._pausedPeriods.map(
                        (p) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pause_circle_outline_rounded,
                                size: 18,
                                color: AppTheme.projectColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.label,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${p.startDateKey} → ${p.endDateKey}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() {
                                  _pausedPeriods = _pausedPeriods
                                      .where((x) => x.id != p.id)
                                      .toList();
                                }),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppTheme.absentRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),
                    const Divider(),
                    const SizedBox(height: 18),

                    // Notification Time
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
