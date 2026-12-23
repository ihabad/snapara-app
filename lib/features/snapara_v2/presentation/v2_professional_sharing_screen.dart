import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 40 — Snapara 2.0 Professional Sharing.
///
/// Fail-closed opt-in sharing: requires explicit recipient email before
/// reviewing share (`Nothing is shared until you confirm.`), granular
/// `INCLUDED` checklist, `ACCESS` controls (`Expires in 7 days`, `Allow
/// download`, `Revoke anytime`), lime `Review share`, `Cancel`, and confirmed
/// 5-tab bottom shell.
class V2ProfessionalSharingScreen extends StatefulWidget {
  const V2ProfessionalSharingScreen({
    this.onReviewShare,
    super.key,
  });

  final ValueChanged<String>? onReviewShare;

  @override
  State<V2ProfessionalSharingScreen> createState() =>
      _V2ProfessionalSharingScreenState();
}

class _V2ProfessionalSharingScreenState
    extends State<V2ProfessionalSharingScreen> {
  final _recipientController = TextEditingController();
  bool _summary = true;
  bool _photos = true;
  bool _fitness = false;
  bool _sleep = false;
  bool _notes = false;
  bool _allowDownload = false;
  String? _validationError;

  @override
  void dispose() {
    _recipientController.dispose();
    super.dispose();
  }

  void _reviewShare() {
    final s = AppLocalizations.of(context);
    final recipient = _recipientController.text.trim();
    if (recipient.isEmpty || !recipient.contains('@')) {
      setState(() => _validationError = s.v2ShareRecipientRequired);
      return;
    }
    setState(() => _validationError = null);
    if (widget.onReviewShare != null) {
      widget.onReviewShare!(recipient);
    } else {
      context.go(SnaparaV2Routes.reportDetail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SnaparaV2CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaV2Routes.reportDetail);
                        }
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.v2ShareTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2ShareSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ShareRecipientEmail,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _recipientController,
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (_) =>
                              setState(() => _validationError = null),
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'coach@example.com',
                            hintStyle: TextStyle(
                              color: SnaparaV2Colors.textMuted,
                            ),
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.lime,
                              ),
                            ),
                          ),
                        ),
                        if (_validationError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _validationError!,
                            style: const TextStyle(
                              color: SnaparaV2Colors.error,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ShareIncludedHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _IncludeCheckRow(
                                label: s.v2ShareChapterSummary,
                                value: _summary,
                                onChanged: (v) => setState(() => _summary = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeCheckRow(
                                label: s.v2ReportExportSelectedPhotos,
                                value: _photos,
                                onChanged: (v) => setState(() => _photos = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeCheckRow(
                                label: s.v2ReportBuilderFitnessRecords,
                                value: _fitness,
                                onChanged: (v) => setState(() => _fitness = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeCheckRow(
                                label: s.v2ReportBuilderSleepRecords,
                                value: _sleep,
                                onChanged: (v) => setState(() => _sleep = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeCheckRow(
                                label: s.v2ReportBuilderPersonalNotes,
                                value: _notes,
                                onChanged: (v) => setState(() => _notes = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ShareAccessHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.v2ShareExpiresSevenDays,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: SnaparaV2Colors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ShareAllowDownload,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Switch(
                                    value: _allowDownload,
                                    onChanged: (v) =>
                                        setState(() => _allowDownload = v),
                                    activeTrackColor: SnaparaV2Colors.lime,
                                    activeThumbColor: SnaparaV2Colors.onLime,
                                    inactiveTrackColor:
                                        SnaparaV2Colors.surfaceElevated,
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.verified_user_outlined,
                                      size: 15,
                                      color: SnaparaV2Colors.limeSoft,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      s.v2ShareRevokeAnytime,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2ShareConsentNotice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SnaparaV2PrimaryButton(
                          label: s.v2ShareReviewAction,
                          onPressed: _reviewShare,
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () =>
                              context.go(SnaparaV2Routes.reportDetail),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2MetadataCancel),
                        ),
                      ],
                    ),
                  ),
                ),
                _ShareBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IncludeCheckRow extends StatelessWidget {
  const _IncludeCheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      dense: true,
      activeColor: SnaparaV2Colors.lime,
      checkColor: SnaparaV2Colors.onLime,
      title: Text(
        label,
        style: const TextStyle(
          color: SnaparaV2Colors.textPrimary,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ShareBottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        border: Border(top: BorderSide(color: SnaparaV2Colors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: SnaparaV2Space.sm,
        horizontal: SnaparaV2Space.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in SnaparaV2Tab.values)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tab.icon,
                  size: 20,
                  color: tab == SnaparaV2Tab.intelligence
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.intelligence
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.intelligence
                        ? SnaparaV2Colors.lime
                        : SnaparaV2Colors.textMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
