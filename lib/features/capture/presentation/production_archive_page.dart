import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/domain/workspace_section.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../data/vault_capture_repository.dart';
import '../domain/capture_media.dart';
import '../presentation/production_capture_controller.dart';

enum _ArchiveBucket { active, trash }

class ProductionArchivePage extends StatefulWidget {
  const ProductionArchivePage({
    required this.capture,
    required this.journeyId,
    required this.onArchiveChanged,
    this.initialTrash = false,
    super.key,
  });

  final ProductionCaptureController capture;
  final String journeyId;
  final VoidCallback onArchiveChanged;
  final bool initialTrash;

  @override
  State<ProductionArchivePage> createState() => _ProductionArchivePageState();
}

class _ProductionArchivePageState extends State<ProductionArchivePage> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  late _ArchiveBucket _bucket;

  @override
  void initState() {
    super.initState();
    _bucket = widget.initialTrash ? _ArchiveBucket.trash : _ArchiveBucket.active;
    if (widget.initialTrash) {
      unawaited(widget.capture.loadTrash(journeyId: widget.journeyId));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  Future<void> _selectPose(CapturePose? pose) async {
    await widget.capture.loadForJourney(
      widget.journeyId,
      pose: pose,
      reset: true,
    );
  }

  Future<void> _openPhotoDetail(
    BuildContext context,
    CapturedPhoto photo,
  ) async {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final originalFuture = widget.capture.readOriginal(photo.id);

    await showSnaparaSheet<void>(
      context,
      title: s.showcasePhotoDetail,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FutureBuilder<Uint8List>(
            future: originalFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return SizedBox(
                  height: 240,
                  child: SnaparaState(
                    kind: SnaparaStateKind.loading,
                    title: s.labReadingOriginal,
                  ),
                );
              }
              final bytes = snapshot.data;
              if (bytes == null) {
                return SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.showcasePhotoUnavailable,
                );
              }
              final screenWidth = MediaQuery.sizeOf(context).width;
              final dpr = MediaQuery.devicePixelRatioOf(context);
              final targetCacheWidth = (screenWidth * dpr).round().clamp(480, 1440);
              return SnaparaPhotoViewer(
                image: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  cacheWidth: targetCacheWidth,
                  semanticLabel: DomainLabels.capturePose(s, photo.pose),
                ),
                caption: s.showcaseOriginalFile,
              );
            },
          ),
          const SizedBox(height: SnaparaSpace.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.brandAccent,
                borderRadius: SnaparaShape.pill,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  s.photoDetailActualBadge,
                  style: sheetContext.metadata.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.pureBlack,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaGroup(
            rows: [
              SnaparaRow(
                icon: Icons.accessibility_new_rounded,
                title: DomainLabels.capturePose(s, photo.pose),
                subtitle: DateFormat.yMMMd(locale).add_jm().format(
                  photo.takenAt.toLocal(),
                ),
              ),
              SnaparaRow(
                icon: Icons.verified_user_outlined,
                title: '${(photo.byteCount / 1024).toStringAsFixed(1)} KB',
                subtitle:
                    'SHA-256 · ${photo.sha256.length > 12 ? photo.sha256.substring(0, 12) : photo.sha256}',
              ),
              if (photo.exifDate != null)
                SnaparaRow(
                  icon: Icons.camera_alt_outlined,
                  title: photo.exifDate!,
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              SnaparaAction(
                label: s.showcaseCompare,
                icon: Icons.compare_outlined,
                kind: SnaparaActionStyle.secondary,
                onPressed: () {
                  if (!widget.capture.compareIds.contains(photo.id)) {
                    widget.capture.toggleCompareSelection(photo.id);
                  }
                  Navigator.pop(sheetContext);
                  context.push('/capture/compare');
                },
              ),
              SnaparaAction(
                label: s.photoDetailExportAction,
                icon: Icons.ios_share_rounded,
                kind: SnaparaActionStyle.secondary,
                onPressed: () {
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(s.photoDetailExportedNotice)),
                  );
                },
              ),
              SnaparaAction(
                label: s.deleteAction,
                icon: Icons.delete_outline_rounded,
                kind: SnaparaActionStyle.secondary,
                onPressed: () async {
                  final ok = await confirmSnaparaAction(
                    sheetContext,
                    title: s.moveToTrashConfirmTitle,
                    confirm: s.deleteAction,
                    cancel: s.cancelAction,
                  );
                  if (!ok || !sheetContext.mounted) return;
                  final deleted = await widget.capture.moveToRecentlyDeleted(
                    photo.id,
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  if (deleted) {
                    widget.onArchiveChanged();
                  }
                },
              ),
              SnaparaAction(
                label: s.photoDetailPermanentDeleteAction,
                icon: Icons.delete_forever_outlined,
                kind: SnaparaActionStyle.secondary,
                outlined: true,
                onPressed: () async {
                  final ok = await confirmSnaparaAction(
                    sheetContext,
                    title: s.deleteForeverConfirmTitle,
                    confirm: s.deleteForeverAction,
                    cancel: s.cancelAction,
                  );
                  if (!ok || !sheetContext.mounted) return;
                  final erased = await widget.capture.permanentlyDelete(
                    photo.id,
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  if (erased) {
                    widget.onArchiveChanged();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _restorePhoto(String id) async {
    final restored = await widget.capture.restoreFromRecentlyDeleted(id);
    if (restored && mounted) {
      widget.onArchiveChanged();
    }
  }

  Future<void> _permanentlyDelete(BuildContext context, String id) async {
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: s.deleteForeverConfirmTitle,
      confirm: s.deleteForeverAction,
      cancel: s.cancelAction,
    );
    if (!ok || !mounted) return;
    final erased = await widget.capture.permanentlyDelete(id);
    if (erased && mounted) {
      widget.onArchiveChanged();
    }
  }

  List<CapturedPhoto> _filterCaptures(
    AppLocalizations s,
    String locale,
    List<CapturedPhoto> all,
  ) {
    if (_query.isEmpty) return all;
    return [
      for (final item in all)
        if (_matchesQuery(s, locale, item, _query)) item,
    ];
  }

  bool _matchesQuery(
    AppLocalizations s,
    String locale,
    CapturedPhoto photo,
    String q,
  ) {
    final pose = DomainLabels.capturePose(s, photo.pose).toLowerCase();
    final isoDate = photo.takenAt.toLocal().toIso8601String().toLowerCase();
    final localizedDate = DateFormat.yMMMd(locale)
        .format(photo.takenAt.toLocal())
        .toLowerCase();
    return pose.contains(q) ||
        isoDate.contains(q) ||
        localizedDate.contains(q) ||
        (photo.exifDate?.toLowerCase().contains(q) ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.capture,
      builder: (context, _) {
        final captures = _filterCaptures(s, locale, widget.capture.captures);
        final trash = widget.capture.trashed;
        final compareCount = widget.capture.compareIds.length;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(SnaparaTab.journey.path);
                      }
                    },
                  ),
                  title: _bucket == _ArchiveBucket.active
                      ? s.showcaseLibrary
                      : s.recentlyDeletedTitle,
                  centerTitle: true,
                  trailing: SnaparaIconButton(
                    label: s.showcaseCompare,
                    icon: Icons.compare_outlined,
                    onPressed: widget.capture.captures.length >= 2
                        ? () => context.push('/capture/compare')
                        : null,
                  ),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.xs),
              SnaparaSegments<_ArchiveBucket>(
                choices: {
                  _ArchiveBucket.active: s.showcaseLibrary,
                  _ArchiveBucket.trash: s.recentlyDeletedTitle,
                },
                value: _bucket,
                onChanged: (next) {
                  setState(() => _bucket = next);
                  if (next == _ArchiveBucket.trash) {
                    unawaited(
                      widget.capture.loadTrash(journeyId: widget.journeyId),
                    );
                  }
                },
              ),
              const SizedBox(height: SnaparaSpace.lg),
              if (_bucket == _ArchiveBucket.active) ...[
                TextField(
                  controller: _search,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: s.searchArchiveHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : SnaparaIconButton(
                            label: s.showcaseClear,
                            icon: Icons.close_rounded,
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Wrap(
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  children: [
                    SnaparaAction(
                      label: s.showcaseAllPhotos,
                      kind: widget.capture.poseFilter == null
                          ? SnaparaActionStyle.primary
                          : SnaparaActionStyle.secondary,
                      onPressed: () => _selectPose(null),
                    ),
                    for (final pose in CapturePose.values)
                      SnaparaAction(
                        label: DomainLabels.capturePose(s, pose),
                        kind: widget.capture.poseFilter == pose
                            ? SnaparaActionStyle.primary
                            : SnaparaActionStyle.secondary,
                        onPressed: () => _selectPose(pose),
                      ),
                  ],
                ),
                if (compareCount > 0) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  SnaparaSurface(
                    child: Wrap(
                      spacing: SnaparaSpace.sm,
                      runSpacing: SnaparaSpace.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          s.labSelectedCount(compareCount),
                          style: context.readingText.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SnaparaAction(
                          label: s.showcaseCompare,
                          icon: Icons.compare_outlined,
                          onPressed: compareCount >= 2
                              ? () => context.push('/capture/compare')
                              : null,
                        ),
                        SnaparaAction(
                          label: s.labClearSelection,
                          kind: SnaparaActionStyle.secondary,
                          onPressed: widget.capture.clearCompareSelection,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                if (widget.capture.loadingArchive && captures.isEmpty)
                  SnaparaState(
                    kind: SnaparaStateKind.loading,
                    title: s.showcaseLoadingPhoto,
                  )
                else if (captures.isEmpty)
                  SnaparaState(
                    kind: SnaparaStateKind.empty,
                    title: _query.isEmpty
                        ? s.showcaseNoPhotos
                        : s.showcaseNoResults,
                    message: _query.isEmpty
                        ? s.showcaseEmptyPhotoMessage
                        : s.labNoMatchesBody,
                  )
                else ...[
                  Wrap(
                    spacing: SnaparaSpace.xs,
                    runSpacing: SnaparaSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTheme.brandAccent,
                          borderRadius: SnaparaShape.pill,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            s.galleryActualPhotosBadge,
                            style: context.metadata.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.pureBlack,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        s.galleryActualPhotosNote,
                        style: context.metadata,
                      ),
                    ],
                  ),
                  const SizedBox(height: SnaparaSpace.sm),
                  Text(s.showcaseThumbnailNotice, style: context.metadata),
                  const SizedBox(height: SnaparaSpace.md),
                  ..._buildDateGroupedGallery(
                    context,
                    captures: captures,
                    locale: locale,
                  ),
                  if (widget.capture.hasMore) ...[
                    const SizedBox(height: SnaparaSpace.lg),
                    SnaparaAction(
                      label: s.labMore,
                      kind: SnaparaActionStyle.secondary,
                      onPressed: widget.capture.loadingArchive
                          ? null
                          : widget.capture.loadMore,
                    ),
                  ],
                ],
              ] else ...[
                if (widget.capture.loadingTrash && trash.isEmpty)
                  SnaparaState(
                    kind: SnaparaStateKind.loading,
                    title: s.showcaseLoadingPhoto,
                  )
                else if (trash.isEmpty)
                  SnaparaState(
                    kind: SnaparaStateKind.empty,
                    title: s.recentlyDeletedEmpty,
                  )
                else
                  for (final item in trash) ...[
                    _TrashItemCard(
                      item: item,
                      capture: widget.capture,
                      locale: locale,
                      onRestore: item.restorable
                          ? () => _restorePhoto(item.photo.id)
                          : null,
                      onDeleteForever: () =>
                          _permanentlyDelete(context, item.photo.id),
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                  ],
              ],
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildDateGroupedGallery(
    BuildContext context, {
    required List<CapturedPhoto> captures,
    required String locale,
  }) {
    final sorted = List<CapturedPhoto>.from(captures)
      ..sort((a, b) => b.takenAt.compareTo(a.takenAt));

    final byYear = <int, Map<int, Map<int, List<CapturedPhoto>>>>{};
    for (final photo in sorted) {
      final local = photo.takenAt.toLocal();
      byYear
          .putIfAbsent(local.year, () => {})
          .putIfAbsent(local.month, () => {})
          .putIfAbsent(local.day, () => [])
          .add(photo);
    }

    final widgets = <Widget>[];
    final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final year in years) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: SnaparaSpace.sm),
          child: Text(
            DateFormat.y(locale).format(DateTime(year)),
            style: context.sectionTitle,
          ),
        ),
      );
      final monthsMap = byYear[year]!;
      final months = monthsMap.keys.toList()..sort((a, b) => b.compareTo(a));
      for (final month in months) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: SnaparaSpace.xs,
              bottom: SnaparaSpace.xs,
            ),
            child: Text(
              DateFormat.MMMM(locale).format(DateTime(year, month)),
              style: context.readingText.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        );
        final daysMap = monthsMap[month]!;
        final days = daysMap.keys.toList()..sort((a, b) => b.compareTo(a));
        for (final day in days) {
          final dayPhotos = daysMap[day]!;
          final dayDate = DateTime(year, month, day);
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(
                top: SnaparaSpace.xs,
                bottom: SnaparaSpace.xs,
              ),
              child: Text(
                DateFormat.yMMMMd(locale).format(dayDate),
                style: context.metadata.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          );
          widgets.add(
            SnaparaPhotoGrid(
              tiles: [
                for (final photo in dayPhotos)
                  _ArchiveTile(
                    photo: photo,
                    capture: widget.capture,
                    locale: locale,
                    selectedForCompare: widget.capture.compareIds.contains(
                      photo.id,
                    ),
                    onOpen: () => _openPhotoDetail(context, photo),
                    onToggleCompare: () =>
                        widget.capture.toggleCompareSelection(photo.id),
                  ),
              ],
            ),
          );
          widgets.add(const SizedBox(height: SnaparaSpace.md));
        }
      }
    }
    return widgets;
  }
}

class _ArchiveTile extends StatelessWidget {
  const _ArchiveTile({
    required this.photo,
    required this.capture,
    required this.locale,
    required this.selectedForCompare,
    required this.onOpen,
    required this.onToggleCompare,
  });

  final CapturedPhoto photo;
  final ProductionCaptureController capture;
  final String locale;
  final bool selectedForCompare;
  final VoidCallback onOpen;
  final VoidCallback onToggleCompare;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final poseLabel = DomainLabels.capturePose(s, photo.pose);
    final dateLabel = DateFormat.MMMd(locale).format(photo.takenAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            InkWell(
              onTap: onOpen,
              borderRadius: SnaparaShape.media,
              child: ClipRRect(
                borderRadius: SnaparaShape.media,
                child: AspectRatio(
                  aspectRatio: .75,
                  child: VaultPhotoThumbnail(
                    capture: photo,
                    controller: capture,
                    semanticLabel: '$poseLabel · $dateLabel',
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 4,
              end: 4,
              child: SnaparaIconButton(
                label: s.showcaseSelect,
                icon: selectedForCompare
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                selected: selectedForCompare,
                onPressed: onToggleCompare,
              ),
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(
          poseLabel,
          style: context.secondaryText.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(dateLabel, style: context.metadata),
      ],
    );
  }
}

class _TrashItemCard extends StatelessWidget {
  const _TrashItemCard({
    required this.item,
    required this.capture,
    required this.locale,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final TrashedPhoto item;
  final ProductionCaptureController capture;
  final String locale;
  final VoidCallback? onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final now = DateTime.now().toUtc();
    final remaining = item.daysRemainingAt(now);
    final poseLabel = DomainLabels.capturePose(s, item.photo.pose);

    return SnaparaSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: SnaparaShape.media,
                child: SizedBox(
                  width: 64,
                  height: 84,
                  child: VaultPhotoThumbnail(
                    capture: item.photo,
                    controller: capture,
                    semanticLabel: poseLabel,
                  ),
                ),
              ),
              const SizedBox(width: SnaparaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$poseLabel · ${DateFormat.yMMMd(locale).format(item.photo.takenAt.toLocal())}',
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.daysLeftToRestore(remaining),
                      style: context.secondaryText,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.md),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              SnaparaAction(
                label: s.restorePhotoAction,
                icon: Icons.restore_rounded,
                onPressed: onRestore,
              ),
              SnaparaAction(
                label: s.deleteForeverAction,
                icon: Icons.delete_forever_outlined,
                kind: SnaparaActionStyle.secondary,
                onPressed: onDeleteForever,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
