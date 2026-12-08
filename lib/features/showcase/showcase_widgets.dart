import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_media.dart';
import '../../core/widgets/snapara_scaffold.dart';
import '../../l10n/generated/app_localizations.dart';

final firstPhotoDate = DateTime(2026, 11, 6);
final latestPhotoDate = DateTime(2026, 12, 6);

enum PreviewPhotoAsset {
  first('assets/showcase/fixture-1.jpg'),
  recent('assets/showcase/fixture-2.jpg');

  const PreviewPhotoAsset(this.path);
  final String path;

  DateTime get date => this == first ? firstPhotoDate : latestPhotoDate;
}

extension ShowcaseContext on BuildContext {
  AppLocalizations get strings => AppLocalizations.of(this);
  String get previewLocale => Localizations.localeOf(this).toLanguageTag();
  String photoDate(DateTime date) =>
      DateFormat.MMMd(previewLocale).format(date);
  String fullDate(DateTime date) =>
      DateFormat.MMMMEEEEd(previewLocale).format(date);
  String sampleTime(int hour, int minutes) =>
      MaterialLocalizations.of(this).formatTimeOfDay(
        TimeOfDay(hour: hour, minute: minutes),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
      );

  void showSampleFeedback() {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.surfaceContainerHigh,
          content: Text(strings.showcasePreviewNotice, style: readingText),
        ),
      );
  }
}

class PreviewTitle extends StatelessWidget {
  const PreviewTitle(this.title, {this.eyebrow, this.trailing, super.key});

  final String title;
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (eyebrow case final label?) ...[
        Text(label, style: context.metadata),
        const SizedBox(height: SnaparaSpace.xs),
      ],
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: SnaparaHeading(title, page: true)),
          if (trailing case final widget?) ...[
            const SizedBox(width: SnaparaSpace.sm),
            widget,
          ],
        ],
      ),
    ],
  );
}

class PreviewPhoto extends StatelessWidget {
  const PreviewPhoto({
    this.photo = PreviewPhotoAsset.recent,
    this.decorative = false,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    super.key,
  });

  final PreviewPhotoAsset photo;
  final bool decorative;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => Image.asset(
    photo.path,
    fit: fit,
    alignment: alignment,
    width: double.infinity,
    height: double.infinity,
    excludeFromSemantics: decorative,
    semanticLabel:
        '${context.strings.showcaseSamplePhoto}, ${context.photoDate(photo.date)}',
    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
        frame != null || wasSynchronouslyLoaded
        ? child
        : SnaparaState(
            kind: SnaparaStateKind.loading,
            title: context.strings.showcaseLoadingPhoto,
            compact: true,
          ),
    errorBuilder: (context, error, stack) => ColoredBox(
      color: context.palette.surfaceContainer,
      child: SnaparaState(
        kind: SnaparaStateKind.error,
        title: context.strings.showcasePhotoUnavailable,
        compact: true,
      ),
    ),
  );
}

class PreviewWeek extends StatelessWidget {
  const PreviewWeek({super.key});

  @override
  Widget build(BuildContext context) {
    final dates = [
      for (var offset = 6; offset >= 0; offset--)
        latestPhotoDate.subtract(Duration(days: offset)),
    ];
    final strings = context.strings;
    void showWeek() => showSnaparaDatePickerForWeek(context, dates);
    if (context.expandedText) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: SnaparaAction(
          label: strings.showcaseWeek,
          icon: Icons.calendar_view_week_rounded,
          kind: SnaparaActionStyle.secondary,
          onPressed: showWeek,
        ),
      );
    }

    return Row(
      children: [
        for (final date in dates)
          Expanded(
            child: _DayMark(date: date, current: date == latestPhotoDate),
          ),
      ],
    );
  }

  void showSnaparaDatePickerForWeek(
    BuildContext context,
    List<DateTime> dates,
  ) {
    showSnaparaSheet<void>(
      context,
      title: context.strings.showcaseWeeklyDates,
      closeLabel: context.strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        surface: false,
        rows: [
          for (final date in dates)
            Semantics(
              selected: date == latestPhotoDate,
              child: SnaparaRow(
                icon: date == latestPhotoDate
                    ? Icons.check_rounded
                    : Icons.today_rounded,
                title: context.fullDate(date),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayMark extends StatelessWidget {
  const _DayMark({required this.date, required this.current});
  final DateTime date;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final locale = context.previewLocale;
    return Semantics(
      label: context.fullDate(date),
      selected: current,
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            DateFormat.E(locale).format(date),
            style: context.metadata,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: current
                  ? context.palette.surfaceContainerHigh
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: Text(
                  DateFormat.d(locale).format(date),
                  style: context.metadata.copyWith(
                    color: context.palette.onSurface,
                    fontSize: 14,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 2,
            width: 12,
            child: current ? ColoredBox(color: context.palette.primary) : null,
          ),
        ],
      ),
    );
  }
}
