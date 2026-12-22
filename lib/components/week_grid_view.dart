import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/timetable.dart';
import '../services/iserv_calendar.dart';
import '../services/teacher_directory.dart';
import '../theme/app_palette.dart';
import '../utils/block_schedule.dart';
import '../utils/lesson_blocks.dart';
import 'class_card.dart';
import 'detail_modal.dart';

/// Wochenansicht für breite Fenster (Desktop): Montag bis Freitag
/// nebeneinander, die Doppelstunden-Blöcke als durchgehende Zeilen.
///
/// Nutzt dieselben Bausteine wie die Tagesansicht ([buildLessonBlocks],
/// [ClassCard], [showLessonDetailModal]), damit Vertretungen,
/// Raumänderungen, Klausuren und Gruppenfilter überall gleich aussehen.
class WeekGridView extends StatelessWidget {
  const WeekGridView({
    super.key,
    required this.days,
    this.todayIndex,
    this.teacherLookup,
    this.calendarEvents = const [],
    this.group,
    this.iservFeatures = true,
    this.onDayTap,
    this.minHeight = 0,
  });

  /// Montag bis Freitag (oder weniger bei unvollständigen Wochen).
  final List<DailyTimetable> days;

  /// Spalte von heute, falls die Woche heute enthält.
  final int? todayIndex;

  final TeacherLookup? teacherLookup;
  final List<IservCalendarEvent> calendarEvents;

  /// Kursgruppe des Nutzers ("A"/"B"): nur deren Karten zeigen.
  final String? group;
  final bool iservFeatures;

  /// Klick auf einen Tageskopf: diesen Tag in der Tagesansicht öffnen.
  final ValueChanged<int>? onDayTap;

  /// Verfügbare Höhe: kurze Wochen strecken ihre Zeilen bis hierher.
  final double minHeight;

  static const double _timeColumnWidth = 64;
  static const double _gap = 8;

  Map<int, TimeSlot> _slots(DailyTimetable day) => {
    for (final slot in day.timeSlots) slot.period: slot,
  };

  bool _hasLessons(Map<int, TimeSlot> slots, int period) =>
      slots[period] != null && nonEmptyLessons(slots[period]!).isNotEmpty;

  List<IservCalendarEvent> _holidaysOn(DateTime date) => [
    for (final e in calendarEvents)
      if (e.isHoliday && _occursOn(e, date)) e,
  ];

  static bool _occursOn(IservCalendarEvent event, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(
      event.start.year,
      event.start.month,
      event.start.day,
    );
    final rawEnd = event.end ?? event.start;
    var end = DateTime(rawEnd.year, rawEnd.month, rawEnd.day);
    // Ganztägige Termine enden um 0 Uhr des Folgetags.
    if (event.end != null &&
        rawEnd.hour == 0 &&
        rawEnd.minute == 0 &&
        end.isAfter(start)) {
      end = end.subtract(const Duration(days: 1));
    }
    return !day.isBefore(start) && !day.isAfter(end);
  }

  /// Klausur im Zeitfenster dieses Blocks?
  bool _examDuring(DateTime date, BlockTime time) {
    DateTime at(TimeOfDay t) =>
        DateTime(date.year, date.month, date.day, t.hour, t.minute);
    final start = at(time.start);
    final end = at(time.end);
    for (final event in calendarEvents) {
      if (!event.isExam) continue;
      final eventEnd = event.end ?? event.start.add(const Duration(minutes: 1));
      if (event.start.isBefore(end) && eventEnd.isAfter(start)) return true;
    }
    return false;
  }

  List<LessonBlock> _blocksFor(Map<int, TimeSlot> slots, int block) {
    final first = BlockSchedule.firstPeriodOfBlock(block);
    final blocks = buildLessonBlocks(slots, [first, first + 1]);
    if (group == null) return blocks;
    return [
      for (final b in blocks)
        if (b.group == null || b.group!.toUpperCase() == group!.toUpperCase())
          b,
    ];
  }

  BlockTime _timeOf(int block) =>
      BlockSchedule.timeFor(block) ?? BlockSchedule.fallbackTimeFor(block);

  void _openDetails(
    BuildContext context,
    DailyTimetable day,
    LessonBlock lessonBlock,
    int block,
  ) {
    // Wie in der Tagesansicht: doppelte Perioden nur einmal ins Modal.
    final lessons = <LessonEntry>[];
    for (final p in lessonBlock.periods) {
      final duplicate = lessons.any(
        (existing) =>
            existing.lesson == p.lesson &&
            existing.teacher == p.teacher &&
            existing.room == p.room &&
            existing.substituteTeacher == p.substituteTeacher,
      );
      if (!duplicate) lessons.add(p);
    }
    final periods = [for (final p in lessonBlock.periods) p.period]..sort();
    showLessonDetailModal(
      context,
      day: day,
      block: block,
      periods: periods.toSet().toList(),
      time: _timeOf(block),
      lessons: lessons,
      teacherLookup: teacherLookup,
      stripGroup: group != null,
      homeworkPeriods: periods.toSet().toList(),
      calendarEvents: [
        for (final e in calendarEvents)
          if (_occursOn(e, day.date)) e,
      ],
      iservFeatures: iservFeatures,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final slotsByDay = [for (final d in days) _slots(d)];

    // Blöcke 1–4 (Stunden 1–8), mehr nur, wenn es spätere Stunden gibt.
    var lastPeriod = 8;
    for (final slots in slotsByDay) {
      for (final period in slots.keys) {
        if (_hasLessons(slots, period) && period > lastPeriod) {
          lastPeriod = period;
        }
      }
    }
    final blockCount = BlockSchedule.blockForPeriod(lastPeriod);
    // Mittagspause zwischen Block 3 und 4, wenn irgendwo nachmittags
    // Unterricht ist.
    final afternoon = slotsByDay.any(
      (slots) => _hasLessons(slots, 7) || _hasLessons(slots, 8),
    );

    Widget timeLabel(int block) {
      final time = _timeOf(block);
      final first = BlockSchedule.firstPeriodOfBlock(block);
      String hhmm(TimeOfDay t) =>
          DateFormat('HH:mm').format(DateTime(0, 1, 1, t.hour, t.minute));
      return SizedBox(
        width: _timeColumnWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$first+${first + 1}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(hhmm(time.start), style: theme.textTheme.labelSmall),
            Text(
              hhmm(time.end),
              style: theme.textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
          ],
        ),
      );
    }

    Widget cell(int dayIndex, int block) {
      final blocks = _blocksFor(slotsByDay[dayIndex], block);
      if (blocks.isEmpty) return const SizedBox.shrink();
      final day = days[dayIndex];
      final isExam = _examDuring(day.date, _timeOf(block));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            Expanded(
              child: _FillOrScale(
                child: ClassCard(
                  block: blocks[i],
                  blockTime: _timeOf(block),
                  compact: true,
                  stripGroup: group != null,
                  teacherLookup: teacherLookup,
                  isExam: isExam,
                  onTap: () => _openDetails(context, day, blocks[i], block),
                ),
              ),
            ),
          ],
        ],
      );
    }

    Widget header(int dayIndex) {
      final date = days[dayIndex].date;
      final today = dayIndex == todayIndex;
      final scheme = theme.colorScheme;
      return Material(
        color: today ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onDayTap == null ? null : () => onDayTap!(dayIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  DateFormat.EEEE().format(date),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: today ? scheme.onPrimaryContainer : null,
                  ),
                ),
                Text(
                  DateFormat('dd.MM.').format(date),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: today ? scheme.onPrimaryContainer : palette.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Ferien/Feiertag: eine Karte über den ganzen Tag statt Stunden.
    final holidays = [for (final d in days) _holidaysOn(d.date)];

    Widget blockRow(int block) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _gap / 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            timeLabel(block),
            for (int d = 0; d < days.length; d++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: _gap),
                  child: holidays[d].isNotEmpty
                      ? const SizedBox.shrink()
                      : cell(d, block),
                ),
              ),
          ],
        ),
      ),
    );

    final lunch = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const SizedBox(width: _timeColumnWidth),
          const SizedBox(width: _gap),
          Expanded(
            child: Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    context.l10n.lunchBreak,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.muted,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
          ),
        ],
      ),
    );

    final grid = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: _timeColumnWidth),
            for (int d = 0; d < days.length; d++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: _gap),
                  child: header(d),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int block = 1; block <= blockCount; block++) ...[
                    if (block == 4 && afternoon) lunch,
                    blockRow(block),
                  ],
                ],
              ),
              // Ferien-Karten über die ganze Spalte.
              Positioned.fill(
                child: Row(
                  children: [
                    const SizedBox(width: _timeColumnWidth),
                    for (int d = 0; d < days.length; d++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: _gap,
                            top: _gap / 2,
                            bottom: _gap / 2,
                          ),
                          child: holidays[d].isEmpty
                              ? const SizedBox.shrink()
                              : _HolidayCard(events: holidays[d]),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
      child: grid,
    );
  }
}

class _HolidayCard extends StatelessWidget {
  const _HolidayCard({required this.events});

  final List<IservCalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.beach_access_outlined, color: palette.muted),
              const SizedBox(height: 8),
              for (final e in events)
                Text(
                  e.title.trim(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Füllt die Zeilenhöhe, wenn der Inhalt hineinpasst; sonst wird er
/// gleichmäßig verkleinert (wie [ScaleToFitHeight]), statt abgeschnitten
/// zu werden.
class _FillOrScale extends SingleChildRenderObjectWidget {
  const _FillOrScale({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFillOrScale();
}

class _RenderFillOrScale extends RenderProxyBox {
  double _scale = 1;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    _scale = 1;
    child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    final natural = child.size.height;
    if (!height.isFinite) {
      size = constraints.constrain(child.size);
    } else if (natural <= height) {
      child.layout(BoxConstraints.tight(Size(width, height)));
      size = Size(width, height);
    } else {
      _scale = height / natural;
      child.layout(BoxConstraints.tight(Size(width / _scale, height / _scale)));
      size = Size(width, height);
    }
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_scale == 1) {
      context.paintChild(child, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }
}
