import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 60 — Snapara 2.0 Reset Password.
///
/// Evaluates real password policy checks (`At least 10 characters`, `One
/// number`, `One symbol`, `Passwords match`) and keeps `Reset password`
/// fail-closed until all 4 rules pass.
class V2ResetPasswordScreen extends StatefulWidget {
  const V2ResetPasswordScreen({
    this.onResetConfirmed,
    super.key,
  });

  final VoidCallback? onResetConfirmed;

  @override
  State<V2ResetPasswordScreen> createState() => _V2ResetPasswordScreenState();
}

class _V2ResetPasswordScreenState extends State<V2ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _hasTenChars => _passwordController.text.length >= 10;
  bool get _hasNumber => RegExp(r'\d').hasMatch(_passwordController.text);
  bool get _hasSymbol =>
      RegExp(r'[^A-Za-z0-9]').hasMatch(_passwordController.text);
  bool get _matches =>
      _passwordController.text.isNotEmpty &&
      _passwordController.text == _confirmController.text;
  bool get _allValid => _hasTenChars && _hasNumber && _hasSymbol && _matches;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final rules = [
      (s.v2ResetRuleTenChars, _hasTenChars),
      (s.v2ResetRuleNumber, _hasNumber),
      (s.v2ResetRuleSymbol, _hasSymbol),
      (s.v2ResetRuleMatch, _matches),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          SnaparaV2Space.gutter,
          SnaparaV2Space.sm,
          SnaparaV2Space.gutter,
          0,
        ),
        child: Row(
          children: [
            SnaparaV2CircleIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.loginRecovery);
                }
              },
            ),
            const Spacer(),
            Text(
              s.appTitle.toUpperCase(),
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 10,
                letterSpacing: 3,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.obsidian,
                shape: BoxShape.circle,
                border: Border.all(
                  color: SnaparaV2Colors.lime.withValues(alpha: 0.45),
                ),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: SnaparaV2Colors.lime,
                size: 22,
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2ResetTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.v2ResetSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2ResetNewPassword,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _passwordController,
            obscureText: _obscure1,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure1
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: SnaparaV2Colors.textMuted,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscure1 = !_obscure1),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2ResetConfirmPassword,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _confirmController,
            obscureText: _obscure2,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure2
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: SnaparaV2Colors.textMuted,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscure2 = !_obscure2),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              children: [
                for (var i = 0; i < rules.length; i++) ...[
                  Row(
                    children: [
                      Icon(
                        rules[i].$2
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 16,
                        color: rules[i].$2
                            ? SnaparaV2Colors.lime
                            : SnaparaV2Colors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rules[i].$1,
                          style: TextStyle(
                            color: rules[i].$2
                                ? SnaparaV2Colors.textPrimary
                                : SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (i < rules.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2ResetSubmit,
            onPressed: _allValid
                ? (widget.onResetConfirmed ??
                      () => context.go(SnaparaV2Routes.loginRecovery))
                : null,
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => context.go(SnaparaV2Routes.loginRecovery),
            style: TextButton.styleFrom(
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(fontSize: 12),
            ),
            child: Text(s.authBackToLogIn),
          ),
        ],
      ),
    );
  }
}
