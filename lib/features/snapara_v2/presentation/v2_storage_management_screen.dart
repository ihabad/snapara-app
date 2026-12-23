import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Snapara 2.0 — Screen 62: Storage Management.
class V2StorageManagementScreen extends StatefulWidget {
  const V2StorageManagementScreen({super.key});

  @override
  State<V2StorageManagementScreen> createState() =>
      _V2StorageManagementScreenState();
}

class _V2StorageManagementScreenState extends State<V2StorageManagementScreen> {
  bool _cacheCleared = false;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.privacySettings);
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: SnaparaV2Colors.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(color: SnaparaV2Colors.hairline),
                          ),
                          child: const Icon(
                            Icons.chevron_left,
                            color: SnaparaV2Colors.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.v2StorageTitle,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              s.v2StorageSubtitle,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.v2StorageUsedValue,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.v2StorageUsedCaption,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: SnaparaV2Colors.obsidian,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: SnaparaV2Colors.hairline,
                                ),
                              ),
                              child: const Icon(
                                Icons.storage_outlined,
                                color: SnaparaV2Colors.textSecondary,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 14,
                            child: Row(
                              children: [
                                const Expanded(
                                  flex: 68,
                                  child: ColoredBox(color: SnaparaV2Colors.lime),
                                ),
                                const SizedBox(width: 2),
                                const Expanded(
                                  flex: 22,
                                  child: ColoredBox(
                                    color: SnaparaV2Colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  flex: _cacheCleared ? 7 : 10,
                                  child: const ColoredBox(
                                    color: SnaparaV2Colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _LegendDot(
                              color: SnaparaV2Colors.lime,
                              label: s.v2StorageLegendOriginals,
                            ),
                            const SizedBox(width: 14),
                            _LegendDot(
                              color: SnaparaV2Colors.textPrimary,
                              label: s.v2StorageLegendMedia,
                            ),
                            const SizedBox(width: 14),
                            _LegendDot(
                              color: SnaparaV2Colors.textMuted,
                              label: s.v2StorageLegendOther,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Column(
                      children: [
                        _StorageRow(
                          dotColor: SnaparaV2Colors.lime,
                          label: s.v2StorageOriginalPhotos,
                          size: s.v2StorageOriginalPhotosSize,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _StorageRow(
                          dotColor: SnaparaV2Colors.textPrimary,
                          label: s.v2StorageFilms,
                          size: s.v2StorageFilmsSize,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _StorageRow(
                          dotColor: SnaparaV2Colors.textMuted,
                          label: s.v2StorageExports,
                          size: s.v2StorageExportsSize,
                        ),
                        const Divider(height: 1, color: SnaparaV2Colors.hairline),
                        _StorageRow(
                          dotColor: SnaparaV2Colors.textMuted,
                          label: s.v2StorageCache,
                          size: _cacheCleared
                              ? s.v2StorageCacheClearedSize
                              : s.v2StorageCacheSize,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: SnaparaV2Colors.textSecondary,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.v2StorageOriginalsGuardNote,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _cacheCleared
                          ? null
                          : () {
                              setState(() => _cacheCleared = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(s.v2StorageCacheClearedToast),
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SnaparaV2Colors.textPrimary,
                        side: const BorderSide(color: SnaparaV2Colors.hairline),
                        backgroundColor: SnaparaV2Colors.surfaceElevated,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(
                        s.v2StorageClearCacheCta,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: () =>
                          context.push(SnaparaV2Routes.exportDelete),
                      icon: const Icon(
                        Icons.ios_share_outlined,
                        color: SnaparaV2Colors.lime,
                        size: 16,
                      ),
                      label: Text(
                        s.v2StorageExportArchiveCta,
                        style: const TextStyle(
                          color: SnaparaV2Colors.lime,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const _Part16BottomNav(),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: SnaparaV2Colors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _StorageRow extends StatelessWidget {
  const _StorageRow({
    required this.dotColor,
    required this.label,
    required this.size,
  });

  final Color dotColor;
  final String label;
  final String size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            size,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            color: SnaparaV2Colors.textMuted,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _Part16BottomNav extends StatelessWidget {
  const _Part16BottomNav();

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
                  color: tab == SnaparaV2Tab.me
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.me
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.me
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