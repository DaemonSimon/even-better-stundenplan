import 'package:better_stundenplan/services/iserv_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adds the school domain when only the name is given', () {
    expect(
      completeIservAccount(' max.mustermann '),
      'max.mustermann@bbs-papenburg.eu',
    );
  });

  test('keeps an account that already has an @', () {
    expect(completeIservAccount('max@example.org'), 'max@example.org');
    expect(completeIservAccount(''), '');
  });
}
