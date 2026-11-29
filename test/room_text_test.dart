import 'package:better_stundenplan/utils/room_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits a blocked room from the room in use', () {
    final room = parseRoomText('C104B003(gesperrt:Prüfung)');
    expect(room.room, 'C104');
    expect(room.short, 'C104');
    expect(room.blockedNote, 'B003 gesperrt: Prüfung');
  });

  test('splits rooms written without a separator', () {
    expect(parseRoomText('C104C103').short, 'C104 / C103');
    expect(parseRoomText('A:C003').short, 'A:C003');
  });

  test('keeps names that are not room codes', () {
    expect(parseRoomText('Sporthalle').short, 'Sporthalle');
    expect(parseRoomText('T3').short, 'T3');
    expect(parseRoomText('B004').isBlocked, isFalse);
  });
}
