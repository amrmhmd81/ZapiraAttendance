import 'package:flutter/material.dart';
import 'package:zapira_attendance/domain/models/class_session.dart';
import 'package:zapira_attendance/domain/utils/date_key_utils.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/widgets/session_type_style.dart';

class SessionEditorDialog extends StatefulWidget {
  const SessionEditorDialog({
    super.key,
    required this.createdBy,
    this.existing,
    this.initialDate,
  });

  final String createdBy;
  final ClassSession? existing;
  final DateTime? initialDate;

  @override
  State<SessionEditorDialog> createState() => _SessionEditorDialogState();
}

class _SessionEditorDialogState extends State<SessionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _locationCtrl;

  late SessionType _type;
  late bool _isRecurring;
  late int _weekday;
  late DateTime _specificDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _locationCtrl = TextEditingController(text: e?.location ?? '');
    _type = e?.type ?? SessionType.lecture;
    _isRecurring = e?.isRecurring ?? !_type.isSpecialEvent;
    final defaultDate = widget.initialDate ?? DateKeyUtils.tomorrow();
    _weekday = e?.weekday ?? defaultDate.weekday;
    _specificDate = (e?.dateKey != null)
        ? DateKeyUtils.fromDateKey(e!.dateKey!)
        : defaultDate;
    final startMin = e?.startMinutes ?? (10 * 60);
    final endMin = e?.endMinutes ?? (12 * 60);
    _startTime = TimeOfDay(hour: startMin ~/ 60, minute: startMin % 60);
    _endTime = TimeOfDay(hour: endMin ~/ 60, minute: endMin % 60);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  String _weekdayLabel(AppLocalizations l10n, int weekday) => switch (weekday) {
        DateTime.saturday => l10n.sat,
        DateTime.sunday => l10n.sun,
        DateTime.monday => l10n.mon,
        DateTime.tuesday => l10n.tue,
        DateTime.wednesday => l10n.wed,
        DateTime.thursday => l10n.thu,
        DateTime.friday => l10n.fri,
        _ => l10n.sun,
      };

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked == null) return;
    setState(() {
      _startTime = picked;
      final startM = picked.hour * 60 + picked.minute;
      final endM = _endTime.hour * 60 + _endTime.minute;
      if (endM <= startM) {
        final nextEnd = (startM + 90).clamp(1, 1439);
        _endTime = TimeOfDay(hour: nextEnd ~/ 60, minute: nextEnd % 60);
      }
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked == null) return;
    setState(() => _endTime = picked);
  }

  Future<void> _pickSpecificDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _specificDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() => _specificDate = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final startMin = _startTime.hour * 60 + _startTime.minute;
    var endMin = _endTime.hour * 60 + _endTime.minute;
    if (endMin <= startMin) {
      endMin = (startMin + 60).clamp(1, 1440);
    }

    final session = ClassSession(
      id: widget.existing?.id ?? '',
      title: _titleCtrl.text.trim(),
      type: _type,
      location: _locationCtrl.text.trim(),
      isRecurring: _isRecurring,
      weekday: _isRecurring ? _weekday : null,
      dateKey: _isRecurring ? null : DateKeyUtils.toDateKey(_specificDate),
      startDateKey: widget.existing?.startDateKey,
      endDateKey: widget.existing?.endDateKey,
      excludedDates: widget.existing?.excludedDates ?? const [],
      startMinutes: startMin,
      endMinutes: endMin,
      createdBy: widget.existing?.createdBy ?? widget.createdBy,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    Navigator.of(context).pop(session);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    const weekdaysOrder = [
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ];

    return AlertDialog(
      title: Text(
        widget.existing == null ? l10n.addSession : l10n.editSession,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.sessionTitle,
                    hintText: l10n.sessionTitleHint,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? l10n.sessionTitle : null,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.sessionType,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SessionType.values.map((t) {
                    final color = SessionTypeStyle.colorOf(t);
                    final selected = _type == t;
                    return ChoiceChip(
                      avatar: Icon(
                        SessionTypeStyle.iconOf(t),
                        size: 16,
                        color: selected ? Colors.white : color,
                      ),
                      label: Text(SessionTypeStyle.labelOf(t, l10n)),
                      selected: selected,
                      selectedColor: color,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _type = t;
                          // Special college events default to specific dates
                          if (widget.existing == null) {
                            _isRecurring = !t.isSpecialEvent;
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _locationCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.sessionLocation,
                    hintText: l10n.sessionLocationHint,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.recurringWeekly),
                  value: _isRecurring,
                  onChanged: (v) => setState(() => _isRecurring = v),
                ),
                if (_isRecurring) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.dayOfWeek,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: weekdaysOrder.map((d) {
                      return ChoiceChip(
                        label: Text(_weekdayLabel(l10n, d)),
                        selected: _weekday == d,
                        onSelected: (_) => setState(() => _weekday = d),
                      );
                    }).toList(),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pickSpecificDate,
                    icon: const Icon(Icons.calendar_today_rounded),
                    label: Text(
                      DateKeyUtils.formatReadableDate(_specificDate, locale),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickStartTime,
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(
                          DateKeyUtils.formatHourMinute(
                            _startTime.hour,
                            _startTime.minute,
                            locale,
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward_rounded, size: 16),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickEndTime,
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(
                          DateKeyUtils.formatHourMinute(
                            _endTime.hour,
                            _endTime.minute,
                            locale,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
