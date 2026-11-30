import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/own_name.dart';

/// Every name is made up.
void main() {
  test('the whole name, in any case or order, with initials and titles', () {
    expect(matchOwnName('Asha Kumar', 'ASHA KUMAR'), NameMatch.full);
    expect(matchOwnName('Asha Kumar', 'KUMAR ASHA'), NameMatch.full);
    expect(matchOwnName('Asha Kumar', 'Mrs. ASHA  R KUMAR'), NameMatch.full);
  });

  test('one shared word is part of the name', () {
    expect(matchOwnName('Asha', 'ASHA KUMAR'), NameMatch.part);
    expect(matchOwnName('Asha Kumar', 'ASHA K'), NameMatch.part);
    expect(matchOwnName('Asha Kumar', 'RAVI KUMAR'), NameMatch.part);
  });

  test('part of a word, an initial or a title is not a match', () {
    expect(matchOwnName('Asha', 'ASHAPURA STORES'), NameMatch.none);
    expect(matchOwnName('A Kumar', 'A RAVI'), NameMatch.none);
    expect(matchOwnName('Mrs Asha', 'MRS RAVI'), NameMatch.none);
    expect(matchOwnName('Asha', 'SWIGGY'), NameMatch.none);
    expect(matchOwnName(null, 'ASHA'), NameMatch.none);
    expect(matchOwnName('Asha', null), NameMatch.none);
  });

  test('a UPI id is read before the @, never its bank', () {
    expect(matchOwnName('Asha Kumar', 'asha.kumar12@okaxis'), NameMatch.full);
    expect(matchOwnName('Axis', 'ravi@axis'), NameMatch.none);
    expect(matchOwnName('Asha', '9876500000@ybl'), NameMatch.none);
  });

  test('a two-letter name still works', () {
    expect(isUsableName('Jo'), isTrue);
    expect(matchOwnName('Jo', 'JO'), NameMatch.full);
  });

  test('a name must have English letters, as bank SMS do', () {
    expect(isUsableName('Asha Kumar'), isTrue);
    expect(isUsableName('A. K. Asha'), isTrue);
    expect(isUsableName(''), isFalse);
    expect(isUsableName('A K'), isFalse);
    expect(isUsableName('ஆஷா'), isFalse);
    expect(isUsableName('Asha2'), isFalse);
  });

  test('the greeting skips initials', () {
    expect(greetingName('Asha Kumar'), 'Asha');
    expect(greetingName('K Asha'), 'Asha');
    expect(greetingName('Jo'), 'Jo');
  });
}
