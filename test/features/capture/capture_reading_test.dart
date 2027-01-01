import 'package:command_parser/command_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/features/capture/domain/capture_reading.dart';

/// What the capture sheet shows for a draft (mockups 12 and 12e).
void main() {
  const words = CommandWords(
    accounts: [
      KnownAccount(id: 'federal', type: AccountType.bank, nickname: 'Federal Primary', isDefault: true),
      KnownAccount(id: 'kiwi', type: AccountType.card, nickname: 'Kiwi card', isDefault: true),
    ],
    categories: [KnownCategory(id: 'food', name: 'Food')],
    people: [KnownPerson(id: 'arun', name: 'Arun', owedPaise: 350000)],
  );
  final now = DateTime(2026, 11, 17, 10);
  CaptureReading read(Command command) => CaptureReading.of(command, words, now: now);

  test('an expense falls back to the default account of its method', () {
    final upi = read(const ExpenseCommand(amountPaise: 25000, categoryId: 'food'));
    expect(upi.chips.map((chip) => '$chip'), ['Amount ₹250', 'Category Food', 'Paid with UPI', 'From Federal Primary']);
    expect(upi.button, 'Add expense · ₹250');
    expect(upi.tone, CaptureTone.money);

    final card = read(const ExpenseCommand(amountPaise: 90000, method: PayMethod.card));
    expect(card.chips.last, const CaptureChip('From', 'Kiwi card', CaptureTone.card));

    final cash = read(const ExpenseCommand(amountPaise: 4000, method: PayMethod.cash));
    expect(cash.chips.map((chip) => '$chip'), ['Amount ₹40', 'Paid with Cash']);
    expect(cash.chips.last.tone, CaptureTone.cash);
  });

  test('a loan names Cash when it came from Cash', () {
    final loan = read(const LoanCommand(amountPaise: 60000, name: 'Ravi', accountId: cashAccountId));
    expect(loan.chips.map((chip) => '$chip'), ['Amount ₹600', 'Friend Ravi', 'From Cash']);
    expect(loan.button, 'Record loan · ₹600');
    expect(read(const LoanCommand(name: 'Ravi')).button, 'Record loan');
  });

  test('a trip to book says when to book and when it travels', () {
    List<String> chips(TripCommand trip) => [for (final chip in read(trip).chips) '$chip'];
    // Tuesday 17 Nov, 10:00.
    expect(chips(TripCommand(tatkal: true, to: 'Madurai', day: DateTime(2026, 11, 19))), [
      'Trip Tatkal · Non-AC',
      'To MADURAI',
      'Book Tomorrow 11:00',
      'Travel Thu 19 Nov',
    ]);
    expect(chips(TripCommand(tatkal: true, ac: true, day: DateTime(2026, 11, 19))).first, 'Trip Tatkal · AC');
    // A week before, or tomorrow when today's 8:00 has passed.
    expect(chips(TripCommand(day: DateTime(2026, 11, 30))), contains('Book Mon 23 Nov 08:00'));
    expect(chips(TripCommand(day: DateTime(2026, 11, 20))), contains('Book Tomorrow 08:00'));
    expect(chips(TripCommand(bus: true, to: 'Salem', day: DateTime(2026, 11, 20))), contains('To Salem'));
    expect(chips(const TripCommand(tatkal: true)), ['Trip Tatkal · Non-AC']);
  });

  test('a repayment is never more than what is owed', () {
    final back = read(const RepaymentCommand(name: 'Arun', amountPaise: 900000, personId: 'arun'));
    expect(back.button, 'Mark received · ₹3,500');
    expect((back.draft! as RepaymentCommand).amountPaise, 350000);
  });

  test('a task says Today, Tomorrow or the day, and its 24-hour time', () {
    String due(DateTime day) => read(TaskCommand(title: 'Call', due: day)).chips.single.value;
    expect(due(DateTime(2026, 11, 17)), 'Today');
    expect(due(DateTime(2026, 11, 18)), 'Tomorrow');
    expect(due(DateTime(2026, 12, 5)), 'Sat 5 Dec');
    expect(read(const TaskCommand(title: 'Call', minute: 6 * 60 + 5)).chips.single.value, '06:05');
  });

  test('a long note is cut short on its chip only', () {
    const text = 'The spare key is with the neighbour upstairs';
    final note = read(const NoteCommand(text));
    expect(note.chips.single.value, 'The spare key is with t…');
    expect((note.draft! as NoteCommand).text, text);
  });
}
