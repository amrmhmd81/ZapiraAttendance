import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:zapira_attendance/data/services/app_update_service.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';

class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({
    super.key,
    required this.release,
    required this.currentVersion,
    required this.updateService,
  });

  final AppReleaseInfo release;
  final String currentVersion;
  final AppUpdateService updateService;

  static Future<void> show(
    BuildContext context, {
    required AppReleaseInfo release,
    required String currentVersion,
    required AppUpdateService updateService,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppUpdateDialog(
        release: release,
        currentVersion: currentVersion,
        updateService: updateService,
      ),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  bool _isInstalling = false;
  double _progress = 0.0;
  String? _errorText;

  Future<void> _startUpdate() async {
    if (kIsWeb) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isDownloading = true;
      _isInstalling = false;
      _progress = 0.0;
      _errorText = null;
    });

    try {
      final ok = await widget.updateService.downloadAndInstall(
        release: widget.release,
        onProgress: (p) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            if (p >= 1.0) _isInstalling = true;
          });
        },
      );
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _isDownloading = false;
          _isInstalling = false;
          _errorText = AppLocalizations.of(context).appUpdateFailed;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isInstalling = false;
          _errorText = AppLocalizations.of(context).appUpdateFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final percent = (_progress * 100).round().clamp(0, 100);

    final isForced = widget.release.isForced;

    return PopScope(
      canPop: !isForced && !_isDownloading,
      child: AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.system_update_rounded, color: cs.primary, size: 28),
        ),
        title: Text(l10n.appUpdateAvailableTitle(widget.release.version)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.appUpdateCurrentVersion(widget.currentVersion),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (isForced) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: cs.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.forceUpdateRequiredNote,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (widget.release.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  constraints: const BoxConstraints(maxHeight: 160),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      widget.release.notes,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
              ],
              if (_isDownloading) ...[
                const SizedBox(height: 18),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 8),
                Text(
                  _isInstalling
                      ? l10n.appUpdateInstalling
                      : l10n.appUpdateDownloading(percent),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (!_isDownloading && !isForced)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.appUpdateLater),
            ),
          FilledButton.icon(
            onPressed: _isDownloading ? null : _startUpdate,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(l10n.appUpdateNow),
          ),
        ],
      ),
    );
  }
}
