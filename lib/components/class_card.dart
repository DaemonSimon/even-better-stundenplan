import '../l10n/l10n.dart';
import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'package:intl/intl.dart';

import '../models/timetable.dart';
import '../services/teacher_directory.dart';
import 'subject_name_label.dart';
import '../utils/room_info.dart';
import '../utils/block_schedule.dart';
import '../utils/dashed_border.dart';

final DateFormat _hhmm = DateFormat('HH:mm');

String _formatTime(TimeOfDay time) =>
    _hhmm.format(DateTime(0, 1, 1, time.hour, time.minute));

/// Amber-Farbe des "Urgency"-Zustands (Balken links an der Karte).
const Color _urgencyAmber = Color(0xFFFFA000);

/// Textfarbe im Urgency-Badge: dunkel für hohen Kontrast.
const Color _urgencyText = Color(0xDE000000);

/// Countdown-Badge für Klassen, die gleich beginnen: "Beginnt in Xm".
/// Überlappt die Kartenoberkante (halb innen, halb außen).
class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge({super.key, required this.remainingMinutes});

  final int remainingMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: _urgencyAmber,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.directions_run, size: 12, color: _urgencyText),
          const SizedBox(width: 4),
          Text(
            context.l10n.startsIn(remainingMinutes),
            style: const TextStyle(
              color: _urgencyText,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Karte für eine Unterrichts-Einheit in der Tagesansicht: flach und
/// dunkel ([palette.card]), ohne Rahmen und Schatten.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.block,
    required this.blockTime,
    this.isUrgent = false,
    this.compact = false,
    this.teacherLookup,
    this.stripGroup = false,
    this.hasHomework = false,
    this.isExam = false,
    this.onTap,
  });

  /// Zusammenfassung der Einheit (Einzel- oder Doppelstunde) mit den
  /// Lehrkraft-Zuständen je Stunde.
  final LessonBlock block;

  final BlockTime blockTime;

  /// Gruppen-Präfixe ("A:"/"B:") aus Fach, Lehrkraft und Raum entfernen
  /// (nach der Gruppen-Filterung).
  final bool stripGroup;

  /// Stunde beginnt gleich: dezenter Amber-Balken links statt Glow.
  final bool isUrgent;

  /// Kompakte Darstellung bei vielen parallelen Kursen.
  final bool compact;

  /// Kollegiums-Nachschlagefunktion für die vollen Namen.
  final TeacherLookup? teacherLookup;

  final bool hasHomework;

  /// In dieser Stunde liegt eine Klausur (IServ-Kalender): roter Hintergrund.
  final bool isExam;

  final VoidCallback? onTap;

  /// Voller Name einer Lehrkraft (Kürzel -> Verzeichnis); ohne Treffer
  /// das rohe Kürzel. Bei [stripGroup] wird ein Gruppen-Präfix entfernt.
  String _name(String raw) {
    final lookup = teacherLookup;
    final split = splitTeacherPrefix(raw);
    final entry = lookup?.call(split.kuerzel);
    final resolved = entry?.fullName ?? split.kuerzel;
    if (!stripGroup) {
      return split.prefix == null ? resolved : '${split.prefix}: $resolved';
    }
    return resolved;
  }

  String _clean(String raw) =>
      stripGroup ? stripGroupPrefix(raw).trim() : raw.trim();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final roomText = parseRoomText(_clean(block.room));
    final room = roomText.short;

    final hPadding = compact ? 10.0 : 16.0;
    final fontSize = compact ? 12.0 : 14.0;
    final subjectSize = compact ? 16.0 : 18.0;

    final rows = <Widget>[
      Padding(
        padding: EdgeInsets.fromLTRB(
          hPadding + (hasHomework ? 22 : 0),
          0,
          hPadding,
          4,
        ),
        child: SubjectNameLabel(
          raw: block.subject,
          stripGroup: stripGroup,
          teacher: block.periods.first.teacher,
          emptyText: context.l10n.nameSubjectPlaceholder,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.onCard,
            fontSize: subjectSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ];

    if (block.hasSubstitution) {
      final groupedPeriods = <List<LessonEntry>>[];
      for (final period in block.periods) {
        final previous = groupedPeriods.isEmpty
            ? null
            : groupedPeriods.last.first;
        if (previous != null &&
            previous.teacher == period.teacher &&
            previous.substituteTeacher == period.substituteTeacher) {
          groupedPeriods.last.add(period);
        } else {
          groupedPeriods.add([period]);
        }
      }

      for (final periods in groupedPeriods) {
        final p = periods.first;
        final isSub = p.isSubstitution;
        rows.add(
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: isSub
                      ? SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _name(p.substituteTeacher!),
                                style: TextStyle(
                                  color: palette.replacement,
                                  fontWeight: FontWeight.w600,
                                  fontSize: fontSize,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _name(p.teacher),
                                style: TextStyle(
                                  color: palette.substitute,
                                  fontSize: fontSize,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: palette.substitute,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Text(
                          _name(p.teacher),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: fontSize,
                          ),
                        ),
                ),
                // Die Stunden nur nennen, wenn der Block geteilt ist; sonst
                // stehen sie schon links in der Zeitspalte.
                if (groupedPeriods.length > 1) ...[
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.periodShort(
                      periods.map((period) => period.period).join('+'),
                    ),
                    style: TextStyle(
                      color: isSub ? palette.replacement : palette.muted,
                      fontSize: fontSize,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    } else {
      // Beim Teamteaching stehen alle Lehrkräfte nebeneinander.
      final teacher = {
        for (final p in block.periods)
          if (p.teacher.trim().isNotEmpty) _name(p.teacher),
      }.join(', ');
      if (teacher.isNotEmpty) {
        rows.add(
          Padding(
            padding: EdgeInsets.fromLTRB(hPadding, 2, hPadding, 2),
            child: Text(
              teacher,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.muted, fontSize: fontSize),
            ),
          ),
        );
      }
    }

    if (room.isNotEmpty) {
      rows.add(
        Padding(
          padding: EdgeInsets.fromLTRB(hPadding, 2, hPadding, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Raumänderung: neuer Raum orange, der gesperrte Raum rot
              // durchgestrichen.
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: room),
                      if (roomText.isBlocked) ...[
                        const TextSpan(text: '  '),
                        TextSpan(
                          text: roomText.blockedRoom,
                          style: TextStyle(
                            color: palette.substitute,
                            fontWeight: FontWeight.w400,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: palette.substitute,
                          ),
                        ),
                      ],
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: roomText.isBlocked
                        ? palette.replacement
                        : palette.muted,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final border = isUrgent
        ? const Border(left: BorderSide(color: _urgencyAmber, width: 4))
        : null;
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        color: isExam ? palette.exam : palette.card,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: rows,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Karte für eine freie Stunde: gestrichelter Rahmen, bewusst leer.
/// Füllt die ihr zugewiesene Zeilenhöhe aus (kein eigener Height-Wert).
class FreePeriodCard extends StatelessWidget {
  const FreePeriodCard({super.key, required this.blockTime});

  final BlockTime blockTime;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DashedBorder(
      radius: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.self_improvement,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Text(
            context.l10n.freePeriod,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Text(
            '${_formatTime(blockTime.start)} – ${_formatTime(blockTime.end)}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontaler Trenner für die Mittagspause (13:15 – 13:45).
class LunchDivider extends StatelessWidget {
  const LunchDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Standard-Zustand: dezent, Text mit deckendem Hintergrund, damit
    // die rote Jetzt-Linie unter ihm verschwindet (kein hässliches
    // Kreuz, wenn sie den Trenner kreuzt). Center hält den Trenner
    // vertikal zentriert, wenn die Zeile zur Füllung des Screens
    // gestreckt wird.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Row(
          children: [
            const Expanded(child: Divider()),
            Container(
              color: theme.scaffoldBackgroundColor,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.restaurant,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.lunchBreak,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
      ),
    );
  }
}
