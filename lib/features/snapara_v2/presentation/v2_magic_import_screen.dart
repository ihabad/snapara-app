import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 08 — Snapara 2.0 Magic Import.
///
/// Multi-select chronological thumbnail grid for importing existing progress
/// photos. Fail-closed: only explicitly selected photos are imported, and
/// importing with 0 selections is rejected.
class V2MagicImportScreen extends StatefulWidget {
  const V2MagicImportScreen({
    this.onImportConfirmed,
    this.onSkip,
    super.key,
  });

  final ValueChanged<List<String>>? onImportConfirmed;
  final VoidCallback? onSkip;

  @override
  State<V2MagicImportScreen> createState() => _V2MagicImportScreenState();
}

class _V2MagicImportScreenState extends State<V2MagicImportScreen> {
  static const _items = [
    (id: 'jun-2024', label: 'Jun 2024', checkDate: false),
    (id: 'jan-2025', label: 'Jan 2025', checkDate: false),
    (id: 'jan-2026', label: 'Jan 2026', checkDate: false),
    (id: 'jun-2026', label: 'Jun 2026', checkDate: true),
    (id: 'oct-2026', label: 'Oct 2026', checkDate: false),
    (id: 'dec-2026', label: 'Dec 2026', checkDate: false),
  ];

  final Set<String> _selectedIds = {
    'jun-2024',
    'jan-2025',
    'jan-2026',
    'jun-2026',
    'oct-2026',
  };
  String? _validationError;

  void _toggle(String id) {
    setState(() {
      if (!_selectedIds.add(id)) {
        _selectedIds.remove(id);
      }
      if (_selectedIds.isNotEmpty) {
        _validationError = null;
      }
    });
  }

  void _confirmImport() {
    final s = AppLocalizations.of(context);
    if (_selectedIds.isEmpty) {
      setState(() => _validationError = s.v2MagicImportNoneSelectedError);
      return;
    }
    setState(() => _validationError = null);
    final ordered = [
      for (final item in _items)
        if (_selectedIds.contains(item.id)) item.id,
    ];
    if (widget.onImportConfirmed != null) {
      widget.onImportConfirmed!(ordered);
    } else {
      context.go('/today');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: SnaparaV2StepHeader(
        progress: 0.85,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(SnaparaV2Routes.privacyIntro);
          }
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2MagicImportTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.v2MagicImportSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: SnaparaV2Space.sm,
              crossAxisSpacing: SnaparaV2Space.sm,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) {
              final item = _items[index];
              final selected = _selectedIds.contains(item.id);
              return _ImportPhotoTile(
                label: item.label,
                checkDateLabel: item.checkDate
                    ? s.v2MagicImportCheckDate
                    : null,
                selected: selected,
                onTap: () => _toggle(item.id),
              );
            },
          ),
          if (_validationError != null) ...[
            const SizedBox(height: SnaparaV2Space.sm),
            Text(
              _validationError!,
              style: const TextStyle(
                color: SnaparaV2Colors.error,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: SnaparaV2Space.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 13,
                color: SnaparaV2Colors.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  s.v2MagicImportSelectionNotice,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2MagicImportAction(_selectedIds.length),
            onPressed: _confirmImport,
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: widget.onSkip ?? () => context.go('/today'),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2PersonalizationSkip),
          ),
        ],
      ),
    );
  }
}

class _ImportPhotoTile extends StatelessWidget {
  const _ImportPhotoTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.checkDateLabel,
  });

  final String label;
  final String? checkDateLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: SnaparaV2Colors.obsidian,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaV2Radius.control,
          side: BorderSide(
            color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
            width: selected ? 1.4 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF171C20), Color(0xFF090B0D)],
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.accessibility_new_rounded,
                    size: 42,
                    color: Color(0x40FFFFFF),
                  ),
                ),
              ),
              if (checkDateLabel != null)
                Positioned(
                  left: 6,
                  top: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.canvas.withValues(alpha: 0.78),
                      borderRadius: SnaparaV2Radius.pill,
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        checkDateLabel!,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: selected
                        ? SnaparaV2Colors.lime
                        : SnaparaV2Colors.canvas.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? SnaparaV2Colors.lime
                          : SnaparaV2Colors.textMuted,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: SnaparaV2Colors.onLime,
                        )
                      : null,
                ),
              ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 6,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
