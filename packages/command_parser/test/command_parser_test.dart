import 'package:command_parser/command_parser.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  group('each phrase in the fixture file', () {
    for (final (line, expected) in phrases) {
      test('"$line"', () => expect(parseCommand(line, words, now: now), expected));
    }
  });

  test('a time already past today is tomorrow\'s', () {
    final evening = DateTime(2026, 11, 17, 19);
    expect(
      parseCommand('task call home 6pm', words, now: evening),
      TaskCommand(title: 'Call home', due: DateTime(2026, 11, 18), minute: 18 * 60),
    );
  });

  test('a weekday is the next one, never today', () {
    // 17 Nov 2026 is a Tuesday.
    expect((parseCommand('task call bank tuesday', words, now: now)! as TaskCommand).due, DateTime(2026, 11, 24));
  });

  test('the defaults are the default account and card, or the only one', () {
    expect(words.defaultBank?.id, 'federal');
    expect(words.defaultCard?.id, 'kiwi');
    const one = CommandWords(
      accounts: [KnownAccount(id: 'b', type: AccountType.bank, nickname: 'Only')],
    );
    expect(one.defaultBank?.id, 'b');
    expect(one.defaultCard, isNull);
  });

  test('works with nothing saved yet', () {
    expect(
      parseCommand('spent 250 on lunch hdfc upi', const CommandWords(), now: now),
      const ExpenseCommand(amountPaise: 25000, method: PayMethod.upi, note: 'Lunch hdfc'),
    );
  });

  test('every line is read in well under a millisecond', () {
    final watch = Stopwatch()..start();
    for (var i = 0; i < 200; i++) {
      for (final (line, _) in phrases) {
        parseCommand(line, words, now: now);
      }
    }
    final each = watch.elapsedMicroseconds / (200 * phrases.length);
    expect(each, lessThan(1000));
  });
}
