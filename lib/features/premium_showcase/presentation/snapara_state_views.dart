import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

enum SnaparaViewStateKind {
  loading,
  empty,
  offline,
  appCheckError,
  networkError,
}

/// Reusable minimalist dark/lime state view for loading, empty, offline,
/// App Check, and network error conditions.
class SnaparaStateView extends StatelessWidget {
  const SnaparaStateView({
    required this.kind,
    this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'Try Again',
    super.key,
  });

  final SnaparaViewStateKind kind;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;

  IconData get _icon => switch (kind) {
    SnaparaViewStateKind.loading => Icons.hourglass_top_rounded,
    SnaparaViewStateKind.empty => Icons.inbox_outlined,
    SnaparaViewStateKind.offline => Icons.cloud_off_rounded,
    SnaparaViewStateKind.appCheckError => Icons.verified_user_outlined,
    SnaparaViewStateKind.networkError => Icons.wifi_tethering_error_rounded,
  };

  String get _defaultTitle => switch (kind) {
    SnaparaViewStateKind.loading => 'Loading Snapara…',
    SnaparaViewStateKind.empty => 'Nothing Logged Yet',
    SnaparaViewStateKind.offline => 'You’re Offline',
    SnaparaViewStateKind.appCheckError => 'App Verification Required',
    SnaparaViewStateKind.networkError => 'Connection Interrupted',
  };

  String get _defaultMessage => switch (kind) {
    SnaparaViewStateKind.loading =>
      'Preparing your encrypted local workspace.',
    SnaparaViewStateKind.empty =>
      'Capture your first check-in or log a meal to start tracking progress.',
    SnaparaViewStateKind.offline =>
      'Local vault records stay available on device. Reconnect to sync account status or restore purchases.',
    SnaparaViewStateKind.appCheckError =>
      'Firebase App Check could not verify this request. Check your network and try again.',
    SnaparaViewStateKind.networkError =>
      'We couldn’t reach Snapara services. Your local encrypted data is unaffected.',
  };

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SnaparaGlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (kind == SnaparaViewStateKind.loading)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: SnaparaTokens.accentLime,
                  ),
                )
              else
                Icon(_icon, size: 28, color: SnaparaTokens.accentLime),
              const SizedBox(height: 14),
              Text(
                title ?? _defaultTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message ?? _defaultMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              if (onRetry != null && kind != SnaparaViewStateKind.loading) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: SnaparaTokens.accentLime,
                      foregroundColor: SnaparaTokens.bgPure,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onRetry,
                    child: Text(
                      retryLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
