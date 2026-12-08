import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zapira_attendance/data/services/app_update_service.dart';
import 'package:zapira_attendance/data/services/push_api_service.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/theme/app_theme.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';
import 'package:zapira_attendance/ui/core/widgets/app_update_dialog.dart';
import 'package:zapira_attendance/ui/core/widgets/member_avatar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  int _selectedColor = 0;
  bool _savingProfile = false;
  bool _generatingLinkCode = false;
  bool _checkingUpdates = false;
  String _currentVersion = '';
  DeviceLinkCodeResult? _linkCodeResult;

  @override
  void initState() {
    super.initState();
    final guest = context.read<AppViewModel>().guest;
    if (guest != null) {
      _nameCtrl.text = guest.displayName;
      _selectedColor = guest.avatarColor;
    }
    _loadCurrentVersion();
  }

  Future<void> _loadCurrentVersion() async {
    final v = await context.read<AppUpdateService>().getCurrentVersion();
    if (mounted) setState(() => _currentVersion = v);
  }

  Future<void> _checkForUpdates() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _checkingUpdates = true);
    try {
      final updateService = context.read<AppUpdateService>();
      final release = await updateService.checkForUpdate();
      if (!mounted) return;
      if (release != null) {
        await AppUpdateDialog.show(
          context,
          release: release,
          currentVersion: _currentVersion.isEmpty ? '1.1.0' : _currentVersion,
          updateService: updateService,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.appUpToDate)),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingUpdates = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.nameTooShort)),
      );
      return;
    }
    setState(() => _savingProfile = true);
    try {
      await context.read<AppViewModel>().saveGuestProfile(
            displayName: name,
            avatarColor: _selectedColor,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.profileUpdated)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _generateLinkCode() async {
    setState(() => _generatingLinkCode = true);
    try {
      final result = await context.read<AppViewModel>().createDeviceLinkCode();
      if (mounted) {
        setState(() => _linkCodeResult = result);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    } finally {
      if (mounted) setState(() => _generatingLinkCode = false);
    }
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).copiedToClipboard),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appVm = context.watch<AppViewModel>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.editProfile,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            MemberAvatar(
                              name: _nameCtrl.text.isEmpty
                                  ? '?'
                                  : _nameCtrl.text,
                              colorIndex: _selectedColor,
                              radius: 28,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextField(
                                controller: _nameCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: l10n.yourName,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: List.generate(
                            AppTheme.avatarColors.length,
                            (idx) {
                              final color = AppTheme.avatarColors[idx];
                              final selected = _selectedColor == idx;
                              return InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () =>
                                    setState(() => _selectedColor = idx),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? cs.onSurface
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: selected
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: FilledButton(
                            onPressed: _savingProfile ? null : _saveProfile,
                            child: _savingProfile
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(l10n.save),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appearance,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: [
                              ButtonSegment(
                                value: ThemeMode.system,
                                icon: const Icon(Icons.brightness_auto_rounded),
                                label: Text(l10n.themeSystem),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                icon: const Icon(Icons.light_mode_rounded),
                                label: Text(l10n.themeLight),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: const Icon(Icons.dark_mode_rounded),
                                label: Text(l10n.themeDark),
                              ),
                            ],
                            selected: {appVm.themeMode},
                            onSelectionChanged: (set) =>
                                appVm.setThemeMode(set.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.language,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'ar',
                                label: Text(l10n.arabic),
                              ),
                              ButtonSegment(
                                value: 'en',
                                label: Text(l10n.english),
                              ),
                            ],
                            selected: {appVm.locale.languageCode},
                            onSelectionChanged: (set) =>
                                appVm.setLocale(Locale(set.first)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.devices_rounded, color: cs.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.linkDeviceTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.linkDeviceSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_linkCodeResult != null) ...[
                          Text(
                            l10n.linkCodeReadyHint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _linkCodeResult!.code,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 3,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _linkCodeResult!.linkUrl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () =>
                                    _copyText(_linkCodeResult!.code),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: Text(l10n.copyCode),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _copyText(_linkCodeResult!.linkUrl),
                                icon: const Icon(Icons.link_rounded, size: 18),
                                label: Text(l10n.copyLink),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  SharePlus.instance.share(
                                    ShareParams(
                                      text: l10n.shareLinkCodeMessage(
                                        _linkCodeResult!.code,
                                        _linkCodeResult!.linkUrl,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.share_rounded, size: 18),
                                label: Text(l10n.shareInvite),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _generatingLinkCode
                                  ? null
                                  : _generateLinkCode,
                              icon: _generatingLinkCode
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.qr_code_rounded, size: 18),
                              label: Text(l10n.generateLinkCode),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.push('/link'),
                              icon: const Icon(Icons.sync_rounded, size: 18),
                              label: Text(l10n.openLinkCodeScreen),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    leading: Icon(
                      appVm.notificationsAuthorized
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_outlined,
                      color: appVm.notificationsAuthorized
                          ? AppTheme.attendedGreen
                          : cs.primary,
                    ),
                    title: Text(
                      l10n.notificationsPermissionTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      appVm.notificationsAuthorized
                          ? l10n.notificationsEnabled
                          : l10n.notificationTimeDesc,
                    ),
                    trailing: appVm.notificationsAuthorized
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppTheme.attendedGreen,
                          )
                        : FilledButton.tonal(
                            onPressed: () =>
                                appVm.requestNotificationsPermission(),
                            child: Text(l10n.enableNotifications),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    leading: Icon(
                      Icons.system_update_rounded,
                      color: cs.primary,
                    ),
                    title: Text(
                      l10n.appVersionTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.appUpdateCurrentVersion(
                        _currentVersion.isEmpty ? '1.1.0' : _currentVersion,
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: _checkingUpdates ? null : _checkForUpdates,
                      child: _checkingUpdates
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.checkForUpdates),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
