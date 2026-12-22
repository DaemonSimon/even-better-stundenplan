import '../l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Extrahiert Gebäude, Etage und Raumnummer aus einem Raum-Kürzel
/// wie "C119" → Gebäude C, Etage 1, Raum 19.
class RoomInfo {
  const RoomInfo({this.building, this.floor, this.room});

  final String? building;
  final String? floor;
  final String? room;
}

/// Raumangabe aus dem Stundenplan, aufgeschlüsselt. Die Seite hängt
/// mehrere Räume und Sperrvermerke ohne Leerzeichen aneinander, z. B.
/// "C104B003(gesperrt:Prüfung)": Raum B003 ist wegen einer Prüfung
/// gesperrt, der Unterricht findet in C104 statt.
class RoomText {
  const RoomText({
    required this.room,
    this.otherRooms = const [],
    this.blockedRoom,
    this.blockedReason,
  });

  /// Raum, in dem der Unterricht stattfindet (mit Gruppen-Präfix, falls
  /// vorhanden).
  final String room;

  /// Weitere Räume derselben Stunde.
  final List<String> otherRooms;

  /// Gesperrter Raum (z. B. "B003") und Grund (z. B. "Prüfung").
  final String? blockedRoom;
  final String? blockedReason;

  bool get isBlocked => blockedRoom != null;

  /// Kurzform für Karte und Widget: "C104" bzw. "C104 / C103".
  String get short => [room, ...otherRooms].join(' / ');

  /// Hinweis zum gesperrten Raum, z. B. "B003 gesperrt: Prüfung".
  String? get blockedNote {
    if (blockedRoom == null) return null;
    final reason = blockedReason?.trim() ?? '';
    return reason.isEmpty
        ? L10n.current.roomBlocked(blockedRoom!)
        : L10n.current.roomBlockedReason(blockedRoom!, reason);
  }
}

final RegExp _blockedRoom = RegExp(
  r'([A-Za-z]{1,3}\d{1,4}[A-Za-z]?)\s*\(\s*gesperrt\s*:?\s*([^)]*)\)',
  caseSensitive: false,
);
final RegExp _roomCode = RegExp(r'[A-Za-z]{1,3}\d{1,4}(?:[A-Za-z](?!\d))?');
final RegExp _groupPrefix = RegExp(r'^([A-Za-z]):\s*');
final RegExp _separators = RegExp(r'[\s/,;]');
final RegExp _roomInfoCode = RegExp(r'^([A-Za-z]+)?(\d+)$');

RoomText parseRoomText(String raw) {
  var text = raw.trim();
  var prefix = '';
  final group = _groupPrefix.firstMatch(text);
  if (group != null) {
    prefix = '${group.group(1)}:';
    text = text.substring(group.end);
  }

  String? blocked;
  String? reason;
  final match = _blockedRoom.firstMatch(text);
  if (match != null) {
    blocked = match.group(1);
    reason = match.group(2);
    text = text.replaceRange(match.start, match.end, ' ').trim();
  }

  // Nur wenn der Rest ausschließlich aus Raumkürzeln besteht, aufteilen –
  // sonst (z. B. "Sporthalle") den Text unverändert lassen.
  final codes = _roomCode.allMatches(text).map((m) => m.group(0)!).toList();
  final onlyCodes =
      codes.isNotEmpty &&
      text.replaceAll(_roomCode, '').replaceAll(_separators, '').isEmpty;
  if (!onlyCodes) {
    final room = text.isEmpty ? (blocked ?? raw.trim()) : text;
    return RoomText(
      room: '$prefix$room',
      blockedRoom: blocked,
      blockedReason: reason,
    );
  }
  return RoomText(
    room: '$prefix${codes.first}',
    otherRooms: codes.skip(1).toList(),
    blockedRoom: blocked,
    blockedReason: reason,
  );
}

/// Parst ein Raum-Kürzel: führende Buchstaben = Gebäude,
/// erste Ziffer = Etage, restliche Ziffern = Raumnummer.
RoomInfo? parseRoomInfo(String raw) {
  final room = raw.trim();
  if (room.isEmpty) return null;
  final match = _roomInfoCode.firstMatch(room);
  if (match == null) return null;
  final building = match.group(1);
  final digits = match.group(2)!;
  if (digits.length >= 2) {
    return RoomInfo(
      building: building,
      floor: digits.substring(0, 1),
      room: digits.substring(1),
    );
  }
  return RoomInfo(building: building, room: digits);
}

/// Öffnet einen Dialog, der Gebäude/Etage/Raum eines Raum-Kürzels erklärt.
void showRoomInfoDialog(BuildContext context, String raw) {
  final info = parseRoomInfo(raw);
  if (info == null) return;
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.meeting_room, size: 22),
          const SizedBox(width: 8),
          Text(raw.trim()),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (info.building != null)
            _RoomInfoRow(
              icon: Icons.apartment,
              label: context.l10n.building,
              value: info.building!,
            ),
          if (info.floor != null)
            _RoomInfoRow(
              icon: Icons.stairs,
              label: context.l10n.floor,
              value: info.floor!,
            ),
          if (info.room != null)
            _RoomInfoRow(
              icon: Icons.door_sliding_outlined,
              label: context.l10n.room,
              value: info.room!,
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.l10n.close),
        ),
      ],
    ),
  );
}

class _RoomInfoRow extends StatelessWidget {
  const _RoomInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
