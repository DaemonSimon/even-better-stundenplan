import '../l10n/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'package:intl/intl.dart';

import '../models/timetable.dart';
import '../pages/calendar_day_page.dart';
import '../services/homework_attachments.dart';
import '../services/iserv_calendar.dart';
import '../services/iserv_mapping.dart';
import '../services/teacher_directory.dart';
import '../utils/block_schedule.dart';
import 'class_card.dart';
import 'detail_modal.dart';
import '../utils/lesson_blocks.dart';

/// Farbe der roten "Jetzt"-Linie.
const Color _nowRed = Color(0xFFF23838);

/// Blau für das Live-Signal in der Zeit-Spalte.
const Color _liveBlue = Color(0xFF3D6B8E);

final DateFormat _hhmm = DateFormat('HH:mm');
final DateFormat _isoDate = DateFormat('yyyy-MM-dd');

/// Tagesansicht: vertikale Timeline mit Zeit-Spalte links und
/// Unterrichtskarten rechts.
///
/// Doppelstunden sind EIN Unterricht: erscheint dieselbe Stunde in zwei
/// aufeinanderfolgenden Stunden (gleicher Block), wird sie zu einer
/// einzigen 90-Minuten-Karte zusammengefasst. Gibt es Nachmittagsunterricht
/// (7./8. Stunde), wird die Mittagspause zwischen der 6. und der 7. Stunde
/// eingezeichnet – endet der Tag mit der 6. Stunde, bleibt sie weg.
class DailyAgendaView extends StatefulWidget {
  const DailyAgendaView({
    super.key,
    required this.day,
    required this.isToday,
    this.clock,
    this.tickInterval,
    this.teacherLookup,
    this.calendarEvents = const [],
    this.minHeight = 0,
    this.group,
    this.iservFeatures = true,
  });

  /// Stundenplan des angezeigten Tages (leere Liste = freier Tag).
  final DailyTimetable day;

  /// Nur für den heutigen Tag gibt es Jetzt-Linie und Countdown.
  final bool isToday;

  /// Uhr-Quelle (testbar); standardmäßig [DateTime.now].
  final DateTime Function()? clock;

  /// Takt für Live-Updates; standardmäßig 30 Sekunden.
  final Duration? tickInterval;

  /// Kollegiums-Nachschlagefunktion: Kürzel -> voller Name / E-Mail.
  final TeacherLookup? teacherLookup;

  final List<IservCalendarEvent> calendarEvents;

  /// Aus bei "Nur Stundenplan": keine Hausaufgaben-Markierung/-Eingabe.
  final bool iservFeatures;

  /// Mindesthöhe der Tagesansicht in Pixeln (z. B. die verfügbare
  /// Viewport-Höhe). Reicht der Inhalt nicht bis hierher (Tag mit wenigen
  /// Stunden), werden die Zeilen gleichmäßig gestreckt, damit unten kein
  /// leerer Raum entsteht. Überschreitet der Inhalt die Höhe, wächst er
  /// ungehindert und der ScrollView übernimmt.
  final double minHeight;

  /// Kursgruppe des Nutzers (z. B. "A"/"B"). Ist sie gesetzt, werden nur
  /// die Karten dieser Gruppe gerendert; die andere Gruppe wird verworfen.
  final String? group;

  @override
  State<DailyAgendaView> createState() => _DailyAgendaViewState();
}

class _DailyAgendaViewState extends State<DailyAgendaView> {
  static const Duration _tick = Duration(seconds: 30);

  late DateTime _now;
  Timer? _timer;

  /// Keys der Tageszeilen (Segment-IDs wie "p1-2", "lunch") für die
  /// Messung der Zeilenhöhen.
  final Map<String, GlobalKey> _rowKeys = {};

  /// Gemessene Höhen der Zeilen – Grundlage für die Position der
  /// "Jetzt"-Linie.
  Map<String, double> _rowHeights = {};
  List<TempAssignment> _homework = const [];

  DateTime _readClock() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _now = _readClock();
    _updateTimer();
    _loadHomework();
  }

  @override
  void didUpdateWidget(DailyAgendaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isToday) {
      _now = _readClock();
    }
    if (oldWidget.isToday != widget.isToday ||
        oldWidget.tickInterval != widget.tickInterval) {
      _updateTimer();
    }
    if (oldWidget.day.date != widget.day.date) _loadHomework();
  }

  Future<void> _loadHomework() async {
    try {
      final expired = await TempAssignmentStore().purgeCompleted();
      for (final task in expired) {
        await HomeworkAttachments.deleteOwned(task.imagePaths);
      }
      final tasks = await TempAssignmentStore().load();
      if (!mounted) return;
      setState(() => _homework = tasks);
    } catch (error) {
      debugPrint(
        'Lokale Hausaufgaben-Badges konnten nicht geladen werden: $error',
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateTimer() {
    _timer?.cancel();
    _timer = null;
    if (widget.isToday) {
      _now = _readClock();
      _timer = Timer.periodic(widget.tickInterval ?? _tick, (_) {
        if (mounted) {
          setState(() => _now = _readClock());
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final slotsByPeriod = <int, TimeSlot>{
      for (final slot in widget.day.timeSlots) slot.period: slot,
    };

    // Ferien/Feiertag (aus dem IServ-Kalender): keine Stundenkarten, nur
    // eine Zeile oben.
    final holidays = [
      for (final e in widget.calendarEvents)
        if (e.isHoliday && _eventOccursOn(e, widget.day.date)) e,
    ];
    if (holidays.isNotEmpty) {
      // Die eigentlichen Ferien zuerst, Feiertage darin danach.
      holidays.sort((a, b) {
        final af = a.title.toLowerCase().contains('ferien') ? 0 : 1;
        final bf = b.title.toLowerCase().contains('ferien') ? 0 : 1;
        return af != bf ? af - bf : a.start.compareTo(b.start);
      });
      return _HolidayDay(events: holidays);
    }

    if (slotsByPeriod.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: Text(context.l10n.noLessonsToday)),
      );
    }

    // Ein Schultag hat 8 Stunden; zusätzliche Stunden aus den Daten
    // werden ebenfalls angezeigt.
    var maxPeriod = 8;
    for (final period in slotsByPeriod.keys) {
      if (period > maxPeriod) maxPeriod = period;
    }

    // Letzte Stunde mit Unterricht: danach endet der Tag. Stunden NACH
    // der Mittagspause ohne Unterricht werden gar nicht mehr gezeichnet.
    var lastLessonPeriod = 0;
    int? firstLessonPeriod;
    for (final period in slotsByPeriod.keys) {
      if (nonEmptyLessons(slotsByPeriod[period]!).isNotEmpty) {
        if (period > lastLessonPeriod) lastLessonPeriod = period;
        if (firstLessonPeriod == null || period < firstLessonPeriod) {
          firstLessonPeriod = period;
        }
      }
    }
    final firstPeriod = firstLessonPeriod ?? 1;

    final nowMinutes = _now.hour * 60 + _now.minute;
    final lunchStartM =
        BlockSchedule.lunchStart.hour * 60 + BlockSchedule.lunchStart.minute;
    final lunchEndM =
        BlockSchedule.lunchEnd.hour * 60 + BlockSchedule.lunchEnd.minute;

    // Läuft gerade die Mittagspause? Dann verschwindet die rote Linie
    // und der Mittagspausen-Trenner wird hervorgehoben.
    final lunchActive = nowMinutes >= lunchStartM && nowMinutes < lunchEndM;

    final segments = <_DaySegment>[];
    // Später Beginn: statt einzelner "Freie Stunde"-Karten EINE schmale
    // Zeile "Frei bis …".
    if (firstPeriod > 1) {
      final start = _periodTime(1).start;
      final end = _periodTime(firstPeriod).start;
      segments.add(
        _DaySegment(
          id: 'late-start',
          time: BlockTime(start, end),
          isBreak: true,
          child: _LateStartDivider(until: end, firstPeriod: firstPeriod),
        ),
      );
    }

    for (int period = firstPeriod; period <= maxPeriod; period++) {
      // Mittagspause zwischen der 6. und der 7. Stunde – aber nur,
      // wenn es überhaupt Nachmittagsunterricht gibt (7./8. Stunde).
      // Endet der Tag mit der 6. Stunde, entfällt der Trenner komplett;
      // beginnt er erst nach der Pause, ebenso.
      if (period == 7 && lastLessonPeriod >= 7 && firstPeriod < 7) {
        segments.add(
          _DaySegment(
            id: 'lunch',
            time: const BlockTime(
              BlockSchedule.lunchStart,
              BlockSchedule.lunchEnd,
            ),
            isBreak: true,
            child: const LunchDivider(),
          ),
        );
      }

      // Nach der letzten Unterrichtsstunde endet der Tag.
      if (period > lastLessonPeriod) break;

      final block = BlockSchedule.blockForPeriod(period);
      final periods = <int>[period];

      // Doppelstunden werden anhand von Fach + Gruppe zusammengeführt
      // (nicht anhand strikt identischer Einträge), damit eine Stunde,
      // in der nur eine der beiden Stunden vertreten ist, EINE Karte
      // bleibt.
      if (period == BlockSchedule.firstPeriodOfBlock(block) &&
          sameCourseInBoth(slotsByPeriod, period, period + 1)) {
        periods.add(period + 1);
      }

      final blocks = buildLessonBlocks(slotsByPeriod, periods);
      segments.add(
        _DaySegment(
          id: 'p${periods.join('-')}',
          time: _timeFor(block, periods),
          child: _buildPeriodRow(
            block: block,
            periods: periods,
            blocks: blocks,
          ),
        ),
      );
      if (periods.length > 1) {
        period++; // zusammengefasste zweite Stunde überspringen
      }
    }

    // Zeilen füllen die verfügbare Höhe: Die ConstrainedBox greift nur,
    // wenn der Inhalt kürzer als die Mindesthöhe ist; das IntrinsicHeight
    // auf Parent-Ebene wandelt die unbegrenzte Höhe des ScrollViews in
    // eine tight Höhe um, sodass die Expanded-Zeilen den überschüssigen
    // Platz gleichmäßig unter sich aufteilen können. Bei langen Tagen
    // entspricht die Höhe exakt der natürlichen Summe – nichts wird
    // gestaucht, der ScrollView übernimmt.
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      child: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final segment in segments)
              segment.isBreak
                  ? KeyedSubtree(
                      key: _rowKeys.putIfAbsent(segment.id, () => GlobalKey()),
                      child: segment.child,
                    )
                  : Expanded(
                      child: KeyedSubtree(
                        key: _rowKeys.putIfAbsent(
                          segment.id,
                          () => GlobalKey(),
                        ),
                        child: segment.child,
                      ),
                    ),
          ],
        ),
      ),
    );

    // Rote "Jetzt"-Linie: wandert über den Tag. Sie wird nur am heutigen
    // Tag UND innerhalb der Schulzeit gezeichnet – vor der ersten bzw.
    // nach der letzten Stunde existiert sie nicht. Während der
    // Mittagspause ist sie ausgeblendet (der Trenner übernimmt die
    // Hervorhebung).
    final dayStart = segments.isEmpty
        ? 0
        : (segments.first.time?.startInMinutes ?? 0);
    final dayEnd = segments.isEmpty
        ? 0
        : (segments.last.time?.endInMinutes ?? dayStart);
    final inSchoolDay = nowMinutes >= dayStart && nowMinutes < dayEnd;

    if (widget.isToday && inSchoolDay && !lunchActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _measureRows(segments);
      });
      content = Stack(
        children: [
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeInOut,
                    left: 0,
                    right: 0,
                    top: _linePosition(_now, segments),
                    child: _NowLine(key: const Key('now-line'), now: _now),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return content;
  }

  static BlockTime _periodTime(int period) =>
      BlockSchedule.periodTimeFor(period) ??
      BlockSchedule.fallbackPeriodTimeFor(period);

  /// Zeitfenster einer Zeile: Doppelstunden bekommen den vollen Block,
  /// Einzelstunden ihre 45 Minuten.
  BlockTime _timeFor(int block, List<int> periods) {
    if (periods.length > 1) {
      return BlockSchedule.timeFor(block) ??
          BlockSchedule.fallbackTimeFor(block);
    }
    return BlockSchedule.periodTimeFor(periods.first) ??
        BlockSchedule.fallbackPeriodTimeFor(periods.first);
  }

  /// Misst die Höhen aller Tageszeilen (für die Position der Jetzt-Linie).
  void _measureRows(List<_DaySegment> segments) {
    final heights = <String, double>{};
    for (final segment in segments) {
      final box =
          _rowKeys[segment.id]?.currentContext?.findRenderObject()
              as RenderBox?;
      if (box != null) heights[segment.id] = box.size.height;
    }

    var changed = heights.length != _rowHeights.length;
    if (!changed) {
      for (final entry in heights.entries) {
        if (_rowHeights[entry.key] != entry.value) {
          changed = true;
          break;
        }
      }
    }
    if (changed && mounted) {
      setState(() => _rowHeights = heights);
    }
  }

  /// Vertikale Position der Jetzt-Linie. Das Zeitfenster einer Zeile wird
  /// auf den KARTEN-Bereich der Zeile abgebildet (ohne die senkrechten
  /// Abstände): bei exaktem Stundenbeginn sitzt die Linie auf der
  /// Oberkante der Karte, bei exaktem Ende auf deren Unterkante –
  /// dazwischen proportional zur vergangenen Zeit.
  double _linePosition(DateTime now, List<_DaySegment> segments) {
    const rowSpacing = 12.0; // senkrechte Abstände der Tageszeilen
    final minutes = now.hour * 60 + now.minute;
    var top = 0.0;
    for (final segment in segments) {
      final height = _rowHeights[segment.id] ?? 0;
      final time = segment.time;
      if (time == null) {
        top += height;
        continue;
      }
      if (minutes < time.startInMinutes) return top;
      if (minutes < time.endInMinutes) {
        // Pausen (Mittagspause): die Linie hält am oberen Rand der
        // Zeile an, statt durch sie hindurchzuwandern.
        if (segment.isBreak) return top + rowSpacing;
        final innerHeight = (height - 2 * rowSpacing).clamp(0.0, height);
        final fraction =
            (minutes - time.startInMinutes) / time.durationInMinutes;
        return top + rowSpacing + fraction * innerHeight;
      }
      top += height;
    }
    return top;
  }

  bool _hasHomework(LessonBlock block) {
    if (!widget.iservFeatures || _homework.isEmpty) return false;
    final date = _isoDate.format(widget.day.date);
    final subject = stripGroupPrefix(block.subject).trim().toLowerCase();
    final periods = [for (final p in block.periods) p.period];
    return _homework.any(
      (task) =>
          task.completedAt == null &&
          task.lessonDate == date &&
          stripGroupPrefix(task.subject).trim().toLowerCase() == subject &&
          task.periods.any(periods.contains),
    );
  }

  List<IservCalendarEvent> _eventsForPeriods(
    List<int> periods,
    BlockTime blockTime,
  ) {
    final date = widget.day.date;
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      blockTime.start.hour,
      blockTime.start.minute,
    );
    final end = DateTime(
      date.year,
      date.month,
      date.day,
      blockTime.end.hour,
      blockTime.end.minute,
    );
    return widget.calendarEvents.where((event) {
      if (_isAllDay(event) && _eventOccursOn(event, date)) {
        return true;
      }
      final eventEnd = event.end ?? event.start.add(const Duration(minutes: 1));
      return event.start.isBefore(end) && eventEnd.isAfter(start);
    }).toList();
  }

  List<IservCalendarEvent> _eventsForDay() => widget.calendarEvents
      .where((event) => _eventOccursOn(event, widget.day.date))
      .toList();

  bool _eventOccursOn(IservCalendarEvent event, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final eventEnd = event.end ?? event.start;
    return event.start.isBefore(endOfDay) &&
        (eventEnd.isAfter(startOfDay) ||
            event.start.isAtSameMomentAs(startOfDay));
  }

  bool _isAllDay(IservCalendarEvent event) =>
      event.start.hour == 0 &&
      event.start.minute == 0 &&
      (event.end == null || event.end!.difference(event.start).inHours >= 23);

  Widget _buildPeriodRow({
    required int block,
    required List<int> periods,
    required List<LessonBlock> blocks,
  }) {
    final time = _timeFor(block, periods);
    final events = _eventsForPeriods(periods, time);
    final dayEvents = _eventsForDay();

    // Gruppen-Filter: nur die Karten der eigenen Gruppe zeigen, die andere
    // Gruppe komplett verwerfen.
    final shown = widget.group == null
        ? blocks
        : [
            for (final b in blocks)
              if (b.group == null ||
                  b.group!.toUpperCase() == widget.group!.toUpperCase())
                b,
          ];

    if (shown.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TimeColumn(
              label: periods.join('+'),
              blockTime: time,
              isLive: false,
              events: events,
              day: widget.day.date,
              dayEvents: dayEvents,
            ),
            const SizedBox(width: 12),
            Expanded(child: FreePeriodCard(blockTime: time)),
          ],
        ),
      );
    }

    // Nur am heutigen Tag markieren: _now ist die Uhrzeit, nicht das Datum.
    final isLive =
        widget.isToday && shown.any((b) => BlockSchedule.isWithin(time, _now));

    // "Urgency": Die Stunde beginnt in <= 5 Minuten, hat aber noch
    // nicht angefangen -> Countdown-Badge.
    final minutesNow = _now.hour * 60 + _now.minute;
    final urgent =
        widget.isToday &&
        minutesNow >=
            time.startInMinutes - BlockSchedule.urgencyWindowMinutes &&
        minutesNow < time.startInMinutes;
    final urgentRemaining = time.startInMinutes - minutesNow;

    final compact = shown.length > 2;
    final cardGap = compact ? 4.0 : 6.0;
    // Klausur in diesem Block: Karten rot einfärben.
    final isExam = events.any((event) => event.isExam);
    final hasHomework = [for (final b in shown) _hasHomework(b)];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TimeColumn(
            label: periods.join('+'),
            blockTime: time,
            isLive: isLive,
            events: events,
            day: widget.day.date,
            dayEvents: dayEvents,
          ),
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < shown.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : cardGap),
                      child: Stack(
                        clipBehavior: Clip.none,
                        fit: StackFit.passthrough,
                        children: [
                          ClassCard(
                            block: shown[i],
                            blockTime: time,
                            isUrgent: urgent,
                            compact: compact,
                            stripGroup: widget.group != null,
                            teacherLookup: widget.teacherLookup,
                            isExam: isExam,
                            hasHomework: hasHomework[i],
                            onTap: () =>
                                _openDetails(shown[i], block, periods, time),
                          ),
                          if (hasHomework[i])
                            Positioned(
                              top: 4,
                              left: 5,
                              child: Tooltip(
                                message: context.l10n.homeworkPresent,
                                child: Icon(
                                  Icons.assignment_outlined,
                                  size: 17,
                                  color: AppPalette.of(context).onCard,
                                ),
                              ),
                            ),
                          if (urgent)
                            Positioned(
                              top: -12,
                              left: -6,
                              child: UrgencyBadge(
                                remainingMinutes: urgentRemaining,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(
    LessonBlock lessonBlock,
    int block,
    List<int> periods,
    BlockTime time,
  ) {
    // Zusammengeführte Doppelstunden bestehen aus identischen Perioden –
    // im Modal reicht EIN Eintrag. Einzige Ausnahme: die partielle
    // Vertretung, wo beide Lehrkraft-Zustände sichtbar bleiben.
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

    showLessonDetailModal(
      context,
      day: widget.day,
      block: block,
      periods: periods,
      time: time,
      lessons: lessons,
      teacherLookup: widget.teacherLookup,
      stripGroup: widget.group != null,
      homeworkPeriods: lessonBlock.periods
          .map((period) => period.period)
          .toSet()
          .toList(),
      onHomeworkChanged: () => unawaited(_loadHomework()),
      calendarEvents: _eventsForDay(),
      iservFeatures: widget.iservFeatures,
    );
  }
}

/// Eine Zeile der Tagesansicht mit ihrem Zeitfenster. `time == null`
/// überspringt die Zeile bei der Interpolation der Jetzt-Linie.
class _DaySegment {
  const _DaySegment({
    required this.id,
    required this.time,
    required this.child,
    this.isBreak = false,
  });

  final String id;
  final BlockTime? time;
  final Widget child;

  /// Pause (z. B. Mittagspause): die Jetzt-Linie hält am oberen Rand der
  /// Zeile an, statt durch sie hindurchzuwandern.
  final bool isBreak;
}

/// Rote "Jetzt"-Linie quer über die Tagesansicht mit Uhrzeit-Pille.
class _NowLine extends StatelessWidget {
  const _NowLine({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final timeText = _hhmm.format(now);

    return SizedBox(
      height: 1.5,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: ColoredBox(color: _nowRed)),
          Positioned(
            right: 8,
            top: -9,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _nowRed,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    timeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ferientag: eine Zeile oben statt der Stundenkarten.
class _HolidayDay extends StatelessWidget {
  const _HolidayDay({required this.events});

  final List<IservCalendarEvent> events;

  /// Letzter Tag eines Termins; ganztägige enden um 0 Uhr des Folgetags.
  static String _until(IservCalendarEvent e) {
    final end = e.end;
    if (end == null) return '';
    final last = end.subtract(const Duration(minutes: 1));
    if (!last.isAfter(e.start)) return '';
    final sameDay =
        last.year == e.start.year &&
        last.month == e.start.month &&
        last.day == e.start.day;
    if (sameDay) return '';
    return L10n.current.untilDate(DateFormat('EEE, dd.MM.').format(last));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final main = events.first;
    final until = _until(main);
    final others = [for (final e in events.skip(1)) e.title];
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(Icons.beach_access, color: scheme.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          main.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (until.isNotEmpty || others.isNotEmpty)
                          Text(
                            [
                              if (until.isNotEmpty) until,
                              ...others,
                            ].join(' · '),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Schmale Zeile am Tagesanfang, wenn der Unterricht später beginnt.
class _LateStartDivider extends StatelessWidget {
  const _LateStartDivider({required this.until, required this.firstPeriod});

  final TimeOfDay until;
  final int firstPeriod;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Container(
            color: theme.scaffoldBackgroundColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Icon(
                  Icons.self_improvement,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.freeUntilP0LessonsStart(
                    _TimeColumn._format(until),
                    firstPeriod,
                  ),
                  style: style,
                ),
              ],
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

/// Linke Zeit-Spalte der Timeline: Haarlinie, Stunden-Label (z. B. "1+2")
/// und Start-/Endzeit.
class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.label,
    required this.blockTime,
    required this.isLive,
    required this.day,
    required this.dayEvents,
    this.events = const [],
  });

  final String label;
  final BlockTime blockTime;
  final bool isLive;
  final List<IservCalendarEvent> events;
  final DateTime day;
  final List<IservCalendarEvent> dayEvents;

  static String _format(TimeOfDay time) =>
      _hhmm.format(DateTime(0, 1, 1, time.hour, time.minute));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = isLive ? _liveBlue : scheme.outlineVariant;

    return SizedBox(
      width: 76,
      child: Container(
        padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(width: 2, color: accent)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isLive ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isLive ? _liveBlue : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (events.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Tooltip(
                  message: context.l10n.showCalendarEntries,
                  child: IconButton(
                    key: const ValueKey('calendar-day-events'),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 20,
                    ),
                    // Termine dieser Stunde, z. B. die Klausur, direkt
                    // als ganze Seite mit Beschreibung.
                    onPressed: () =>
                        openCalendarEvents(context, day: day, events: events),
                    icon: Icon(
                      Icons.event_outlined,
                      size: 15,
                      color: scheme.tertiary,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 5),
            _MaskedTimeText(
              text: _format(blockTime.start),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
              scheme: scheme,
            ),
            _MaskedTimeText(
              text: _format(blockTime.end),
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              scheme: scheme,
            ),
          ],
        ),
      ),
    );
  }
}

/// Uhrzeit in der linken Spalte mit deckendem App-Hintergrund: Die rote
/// Jetzt-Linie läuft unter dem Text durch, statt ihn durchzustreichen.
class _MaskedTimeText extends StatelessWidget {
  const _MaskedTimeText({
    required this.text,
    required this.style,
    required this.scheme,
  });

  final String text;
  final TextStyle? style;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    // Gleiche Farbe wie der Seitenhintergrund, sonst sieht man Kästchen.
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(text, style: style),
    );
  }
}
