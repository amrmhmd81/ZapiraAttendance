import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:zapira_attendance/data/repositories/group_repository.dart';
import 'package:zapira_attendance/domain/models/join_request.dart';
import 'package:zapira_attendance/l10n/generated/app_localizations.dart';
import 'package:zapira_attendance/ui/core/view_models/app_view_model.dart';

class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key, required this.initialCode});

  final String initialCode;

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  late final TextEditingController _codeCtrl;
  final TextEditingController _messageCtrl = TextEditingController();

  InvitePreview? _preview;
  bool _isLookingUp = false;
  bool _isSubmitting = false;
  bool _requestSubmitted = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.initialCode);
    if (widget.initialCode.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookupCode());
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupCode() async {
    final l10n = AppLocalizations.of(context);
    final raw = _codeCtrl.text.trim();
    if (raw.isEmpty) return;

    setState(() {
      _isLookingUp = true;
      _errorText = null;
      _preview = null;
    });

    try {
      final repo = context.read<GroupRepository>();
      final preview = await repo.lookupInviteCode(raw);
      if (!mounted) return;
      if (preview == null) {
        setState(() => _errorText = l10n.inviteCodeInvalid);
      } else {
        final appVm = context.read<AppViewModel>();
        final alreadyIn = appVm.groups.any((g) => g.id == preview.groupId);
        if (alreadyIn) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.alreadyMember)),
          );
          context.go('/group/${preview.groupId}');
          return;
        }
        setState(() => _preview = preview);
      }
    } catch (_) {
      if (mounted) setState(() => _errorText = l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _isLookingUp = false);
    }
  }

  Future<void> _sendRequest() async {
    final preview = _preview;
    final appVm = context.read<AppViewModel>();
    final guest = appVm.guest;
    if (preview == null || guest == null) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final repo = context.read<GroupRepository>();
      await repo.submitJoinRequest(
        groupId: preview.groupId,
        guest: guest,
        message: _messageCtrl.text.trim(),
      );
      await appVm.addPendingGroup(preview.groupId);
      if (!mounted) return;
      setState(() => _requestSubmitted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).joinRequestSent)),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _errorText = AppLocalizations.of(context).errorGeneric);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appVm = context.watch<AppViewModel>();
    final guest = appVm.guest;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Auto-navigate when admin approves the request in real time!
    if (_preview != null &&
        appVm.groups.any((g) => g.id == _preview!.groupId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/group/${_preview!.groupId}');
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.joinGroup),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/groups');
            }
          },
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _lookupCode(),
                      decoration: InputDecoration(
                        labelText: l10n.inviteCode,
                        hintText: l10n.inviteCodeHint,
                        prefixIcon: const Icon(Icons.vpn_key_rounded),
                        errorText: _errorText,
                        suffixIcon: IconButton(
                          onPressed: _isLookingUp ? null : _lookupCode,
                          icon: _isLookingUp
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_preview == null)
                      FilledButton.icon(
                        onPressed: _isLookingUp ? null : _lookupCode,
                        icon: const Icon(Icons.search_rounded),
                        label: Text(l10n.confirm),
                      )
                    else ...[
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: cs.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.celebration_rounded,
                              size: 36,
                              color: cs.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.invitePreviewTitle,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _preview!.groupName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (guest != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                l10n.invitePreviewSubtitle(
                                  _preview!.groupName,
                                  guest.displayName,
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_requestSubmitted && guest != null)
                        StreamBuilder<JoinRequest?>(
                          stream: context
                              .read<GroupRepository>()
                              .streamMyJoinRequest(
                                _preview!.groupId,
                                guest.uid,
                              ),
                          builder: (context, snapshot) {
                            final req = snapshot.data;
                            final isRejected =
                                req?.status == JoinRequestStatus.rejected;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isRejected
                                        ? cs.error.withValues(alpha: 0.1)
                                        : cs.secondaryContainer
                                            .withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isRejected
                                            ? Icons.cancel_outlined
                                            : Icons.hourglass_bottom_rounded,
                                        color: isRejected
                                            ? cs.error
                                            : cs.secondary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          isRejected
                                              ? l10n.requestRejected
                                              : l10n.joinRequestSent,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (isRejected)
                                  FilledButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _sendRequest,
                                    child: Text(l10n.resubmitRequest),
                                  )
                                else
                                  OutlinedButton(
                                    onPressed: () => context.go('/groups'),
                                    child: Text(l10n.myGroups),
                                  ),
                              ],
                            );
                          },
                        )
                      else ...[
                        TextField(
                          controller: _messageCtrl,
                          maxLines: 2,
                          maxLength: 200,
                          decoration: InputDecoration(
                            labelText: l10n.optionalJoinMessage,
                            hintText: l10n.optionalJoinMessageHint,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _isSubmitting ? null : _sendRequest,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(l10n.sendJoinRequest),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
