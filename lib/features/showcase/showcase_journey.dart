import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_media.dart';
import '../../core/widgets/snapara_scaffold.dart';
import 'showcase_widgets.dart';

class TodayPreview extends StatelessWidget {
  const TodayPreview({
    required this.onCapture,
    required this.onCompare,
    required this.onProfile,
    super.key,
  });

  final VoidCallback onCapture;
  final VoidCallback onCompare;
  final VoidCallback onProfile;

  Future<void> _openSchedule(BuildContext context, {required bool quickLog}) {
    final thisContext = context;
    final strings = context.strings;
    final choices = quickLog
        ? [
            (Icons.restaurant_rounded, strings.showcaseNutrition),
            (Icons.bedtime_outlined, strings.showcaseSleep),
            (Icons.directions_walk_rounded, strings.showcaseActivity),
            (Icons.edit_note_rounded, strings.showcaseHabits),
          ]
        : [
            (Icons.calendar_today_rounded, context.fullDate(latestPhotoDate)),
            (Icons.restaurant_rounded, strings.showcaseBreakfast),
            (Icons.directions_walk_rounded, strings.showcaseWalk),
          ];
    return showSnaparaSheet<void>(
      context,
      title: quickLog ? strings.showcaseQuickLog : strings.showcasePlanner,
      closeLabel: strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        rows: [
          for (final (icon, label) in choices)
            SnaparaRow(
              icon: icon,
              title: label,
              onTap: quickLog
                  ? () {
                      Navigator.pop(context);
                      if (thisContext.mounted) thisContext.showSampleFeedback();
                    }
                  : null,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PreviewTitle(
          strings.showcaseTodayTitle,
          eyebrow: context.fullDate(latestPhotoDate),
          trailing: SnaparaIconButton(
            label: strings.showcaseProfile,
            icon: Icons.person_outline_rounded,
            onPressed: onProfile,
          ),
        ),
        const SizedBox(height: SnaparaSpace.md),
        const PreviewWeek(),
        const SizedBox(height: SnaparaSpace.xl),
        ClipRRect(
          borderRadius: SnaparaShape.media,
          child: const AspectRatio(
            aspectRatio: 1.6,
            child: PreviewPhoto(alignment: Alignment.topCenter),
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Text(strings.showcasePhotoToday, style: context.metadata),
        const SizedBox(height: SnaparaSpace.lg),
        Text(
          strings.showcaseJourneyDays(30, 90),
          style: context.sectionTitle.copyWith(
            fontFeatures: context.metadata.fontFeatures,
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(strings.showcasePhotoDays(12), style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.md),
        Wrap(
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.sm,
          children: [
            SnaparaAction(
              label: strings.showcaseCapture,
              icon: Icons.camera_alt_outlined,
              onPressed: onCapture,
            ),
            SnaparaAction(
              label: strings.showcaseCompare,
              icon: Icons.compare_outlined,
              kind: SnaparaActionStyle.secondary,
              onPressed: onCompare,
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaHeading(strings.showcaseTimeline),
        const SizedBox(height: SnaparaSpace.xs),
        Wrap(
          spacing: SnaparaSpace.sm,
          children: [
            SnaparaAction(
              label: strings.showcaseQuickLog,
              icon: Icons.add_rounded,
              kind: SnaparaActionStyle.plain,
              onPressed: () => _openSchedule(context, quickLog: true),
            ),
            SnaparaAction(
              label: strings.showcasePlanner,
              icon: Icons.calendar_month_outlined,
              kind: SnaparaActionStyle.plain,
              onPressed: () => _openSchedule(context, quickLog: false),
            ),
          ],
        ),
        SnaparaGroup(
          surface: false,
          inset: 36,
          rows: [
            SnaparaRow(
              icon: Icons.restaurant_rounded,
              title: strings.showcaseBreakfast,
              subtitle: context.sampleTime(8, 30),
              inset: 0,
            ),
            SnaparaRow(
              icon: Icons.camera_alt_outlined,
              title: strings.showcaseFrontPhoto,
              subtitle: context.sampleTime(11, 0),
              inset: 0,
              onTap: onCompare,
            ),
            SnaparaRow(
              icon: Icons.directions_walk_rounded,
              title: strings.showcaseWalk,
              subtitle: context.sampleTime(16, 0),
              inset: 0,
            ),
          ],
        ),
      ],
    );
  }
}

class ProgressPreview extends StatelessWidget {
  const ProgressPreview({
    required this.onCompare,
    required this.onLibrary,
    super.key,
  });

  final VoidCallback onCompare;
  final VoidCallback onLibrary;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PreviewTitle(
          strings.showcaseProgress,
          trailing: SnaparaIconButton(
            label: strings.showcaseLibrary,
            icon: Icons.photo_library_outlined,
            onPressed: onLibrary,
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaHeading(strings.showcaseComparePhotos),
        const SizedBox(height: SnaparaSpace.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, photo) in PreviewPhotoAsset.values.indexed) ...[
              if (index > 0) const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: SnaparaShape.media,
                      child: AspectRatio(
                        aspectRatio: .75,
                        child: PreviewPhoto(photo: photo),
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      context.photoDate(photo.date),
                      style: context.metadata,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaAction(
          label: strings.showcaseCompare,
          icon: Icons.compare_outlined,
          kind: SnaparaActionStyle.secondary,
          onPressed: onCompare,
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaGroup(
          surface: false,
          inset: 36,
          rows: [
            SnaparaRow(
              icon: Icons.photo_library_outlined,
              title: strings.showcaseLibrary,
              inset: 0,
              onTap: onLibrary,
            ),
            SnaparaRow(
              icon: Icons.timeline_rounded,
              title: strings.showcaseTimeline,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.book_outlined,
              title: strings.showcaseRecords,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.flag_outlined,
              title: strings.showcaseMilestones,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.bookmark_border_rounded,
              title: strings.showcaseSaved,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.center_focus_weak_rounded,
              title: strings.showcaseQuality,
              inset: 0,
              onTap: context.showSampleFeedback,
            ),
          ],
        ),
      ],
    );
  }
}

class LifestylePreview extends StatelessWidget {
  const LifestylePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final records = [
      (
        Icons.restaurant_rounded,
        strings.showcaseNutrition,
        strings.showcaseOatBowl,
        context.sampleTime(8, 30),
      ),
      (
        Icons.bedtime_outlined,
        strings.showcaseSleep,
        strings.showcaseSleepDuration(7, 45),
        context.sampleTime(7, 15),
      ),
      (
        Icons.directions_walk_rounded,
        strings.showcaseActivity,
        strings.showcaseActivityDuration(28),
        context.sampleTime(16, 0),
      ),
      (
        Icons.edit_note_rounded,
        strings.showcaseHabits,
        strings.showcaseJournalNote,
        context.sampleTime(19, 40),
      ),
    ];
    const minutes = [425, 443, 398, 460, 420, 454, 465];
    final longestRecord = minutes.reduce(
      (first, second) => first > second ? first : second,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PreviewTitle(
          strings.showcaseLifestyle,
          eyebrow: context.fullDate(latestPhotoDate),
        ),
        const SizedBox(height: SnaparaSpace.md),
        const PreviewWeek(),
        const SizedBox(height: SnaparaSpace.lg),
        for (final (index, record) in records.indexed) ...[
          if (index > 0) const SnaparaDivider(indent: 33),
          _DailyRecord(record: record),
        ],
        const SnaparaDivider(),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaChart(
          label: strings.showcaseSleepWeek,
          points: [
            for (final (index, duration) in minutes.indexed)
              (
                fraction: duration / longestRecord,
                day: DateFormat.E(
                  context.previewLocale,
                ).format(latestPhotoDate.subtract(Duration(days: 6 - index))),
                value: strings.showcaseSleepDuration(
                  duration ~/ 60,
                  duration % 60,
                ),
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaStatus(
          strings.showcaseLifestyleOptional,
          icon: Icons.lock_outline_rounded,
        ),
      ],
    );
  }
}

class _DailyRecord extends StatelessWidget {
  const _DailyRecord({required this.record});

  final (IconData, String, String, String) record;

  @override
  Widget build(BuildContext context) {
    final (icon, title, value, time) = record;
    return InkWell(
      onTap: context.showSampleFeedback,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SnaparaSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 21, color: context.palette.onSurfaceVariant),
            const SizedBox(width: SnaparaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.metadata),
                  const SizedBox(height: 4),
                  Text(value, style: context.readingText),
                  if (context.expandedText) ...[
                    const SizedBox(height: 4),
                    Text(time, style: context.metadata),
                  ],
                ],
              ),
            ),
            if (!context.expandedText) ...[
              const SizedBox(width: SnaparaSpace.sm),
              Text(time, style: context.metadata),
            ],
          ],
        ),
      ),
    );
  }
}
