import 'package:better_stundenplan/services/school_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only school addresses count as school accounts', () {
    expect(SchoolAccount.matches('max.mustermann@bbs-papenburg.eu'), isTrue);
    expect(SchoolAccount.matches('Max@BBS-Papenburg.de '), isTrue);
    expect(SchoolAccount.matches('max@gmail.com'), isFalse);
    expect(SchoolAccount.matches('max@bbs-papenburg.eu.example.org'), isFalse);
    expect(SchoolAccount.matches('demo'), isFalse);
    expect(SchoolAccount.matches(null), isFalse);
  });
}
