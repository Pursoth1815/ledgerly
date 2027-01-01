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

  test('a past day without a time is at 10:00 am, and today is now (owner, 1 Jan 2027)', () {
    expect(paidWhen(DateTime(2026, 11, 16), null, now), DateTime(2026, 11, 16, 10));
    expect(paidWhen(DateTime(2026, 11, 16), 18 * 60 + 30, now), DateTime(2026, 11, 16, 18, 30));
    expect(paidWhen(null, 9 * 60, now), DateTime(2026, 11, 17, 9));
    expect(paidWhen(null, null, now), isNull);
  });

  group('Tamil and speech', () {
    for (final (line, expected) in spoken) {
      test('"$line"', () => expect(parseCommand(line, words, now: now), expected));
    }
  });

  group('what a line leaves out, said after it (owner, 1 Jan 2027)', () {
    const loan = LoanCommand(amountPaise: 25000, name: 'Ravi', about: 'Emergency');
    Command? added(String line, String more, String joint) =>
        parseCommand(addToLine(line, more, joint, words, now: now), words, now: now);

    test('the reason, in either language, with or without "for"', () {
      for (final more in const ['emergency', 'for emergency', 'எமர்ஜென்சிக்கு']) {
        expect(added('I gave 250 to Ravi', more, 'for'), loan, reason: more);
        expect(added('ரவிக்கு 250 கடன் கொடுத்தேன்', more, 'for'), loan, reason: more);
      }
      expect(added('lent 250 to Ravi for', 'emergency', 'for'), loan);
    });

    test('who it was for, and the amount', () {
      expect(added('lent 250 for emergency', 'Ravi', 'to'), loan);
      expect(added('lent 250 for emergency', 'ரவிக்கு', 'to'), loan);
      expect(added('lent to Ravi for emergency', '250 rupees', ''), loan);
    });

    test('a whole new entry takes its place', () {
      expect(added('I gave 250 to Ravi', 'spent 40 on tea', 'for'), parseCommand('spent 40 on tea', words, now: now));
      expect(added('I gave 250 to Ravi', 'who owes me', 'for'), const OwedQuestion());
    });
  });

  test('an app by the name it was called', () {
    const apps = ['Google Maps', 'Google Pay', 'WhatsApp', 'WhatsApp Business', 'YouTube', 'Chrome'];
    expect(closestName('Whats app', apps), 'WhatsApp');
    expect(closestName('maps', apps), 'Google Maps');
    expect(closestName('gpay', apps), 'Google Pay');
    expect(closestName('Crome', apps), 'Chrome');
    expect(closestName('Spotify', apps), isNull);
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
