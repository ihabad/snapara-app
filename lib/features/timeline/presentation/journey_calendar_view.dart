import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../capture/presentation/production_capture_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../domain/timeline_event.dart';
import 'today_controller.dart';

/// Screen 40 — Journey Calendar.
/// Interactive monthly calendar displaying actual recorded check-in dates and
/// encrypted vault entries for the selected date.
class JourneyCalendarView extends StatefulWidget {
  const JourneyCalendarView({
    required this.journeys,
    required this.today,
    this.capture,
    super.key,
  });

  final JourneyController journeys;
  final TodayController today;
  final ProductionCaptureController? capture;

  @override
  State<JourneyCalendarView> createState() => _JourneyCalendarViewState();
}

class _JourneyCalendarViewState extends State<JourneyCalendarView> {
  late DateTime _visibleMonth = DateTime(
    widget.today.selectedDate.year,
    widget.today.selectedDate.month,
  );
  late DateTime _selectedDay = DateTime(
    widget.today.selectedDate.year,
    widget.today.selectedDate.month,
    widget.today.selectedDate.day,
  );

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _selectDay(DateTime day) {
    setState(() => _selectedDay = day);
    final active = widget.journeys.activeJourney;
    if (active != null) {
      unawaited(widget.today.selectDate(day, journeyId: active.id));
    }
  }

  String _dayKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final palette = context.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.journeys,
        widget.today,
        ?widget.capture,
      ]),
      builder: (context, _) {
        final recordedDays = <String, int>{};
        for (final photo in widget.capture?.captures ?? const []) {
          final local = photo.takenAt.toLocal();
          final key = _dayKey(local);
          recordedDays[key] = (recordedDays[key] ?? 0) + 1;
        }
        for (final event in widget.today.summary?.events ?? const []) {
          if (event.type == TimelineEventType.journeyStarted) continue;
          final local = event.occurredAt.toLocal();
          final key = _dayKey(local);
          recordedDays[key] = (recordedDays[key] ?? 0) + 1;
        }

        final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month);
        final daysInMonth = DateTime(
          _visibleMonth.year,
          _visibleMonth.month + 1,
          0,
        ).day;
        final leadingBlanks = firstOfMonth.weekday - 1;
        final monthLabel = DateFormat.yMMMM(locale).format(firstOfMonth);
        final selectedKey = _dayKey(_selectedDay);
        final selectedCount = recordedDays[selectedKey] ?? 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(SnaparaSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.journeyCalendarHeading, style: context.cardTitle),
                    const SizedBox(height: SnaparaSpace.sm),
                    Row(
                      children: [
                        IconButton(
                          tooltip: s.showcaseBack,
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Text(
                            monthLabel,
                            textAlign: TextAlign.center,
                            style: context.sectionTitle,
                          ),
                        ),
                        IconButton(
                          tooltip: monthLabel,
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemCount: leadingBlanks + daysInMonth,
                      itemBuilder: (context, index) {
                        if (index < leadingBlanks) {
                          return const SizedBox.shrink();
                        }
                        final dayNum = index - leadingBlanks + 1;
                        final date = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month,
                          dayNum,
                        );
                        final key = _dayKey(date);
                        final isSelected = key == selectedKey;
                        final hasRecord = (recordedDays[key] ?? 0) > 0;

                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: DateFormat.yMMMd(locale).format(date),
                          child: Material(
                            color: isSelected
                                ? AppTheme.brandAccent
                                : (hasRecord
                                      ? palette.surfaceContainerHigh
                                      : Colors.transparent),
                            borderRadius: SnaparaShape.control,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _selectDay(date),
                              splashFactory: NoSplash.splashFactory,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '$dayNum',
                                      style: context.metadata.copyWith(
                                        fontWeight: isSelected || hasRecord
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        color: isSelected
                                            ? AppTheme.pureBlack
                                            : palette.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (hasRecord)
                                    Container(
                                      width: 4,
                                      height: 4,
                                      margin: const EdgeInsets.only(top: 2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppTheme.pureBlack
                                            : context.accentInk,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SnaparaSpace.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: SnaparaShape.card,
                border: Border.all(color: context.hairlineColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(SnaparaSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat.yMMMMd(locale).format(_selectedDay),
                      style: context.cardTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      selectedCount == 0
                          ? s.journeyCalendarNoEntries
                          : s.journeyCalendarCheckedIn(selectedCount),
                      style: context.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
