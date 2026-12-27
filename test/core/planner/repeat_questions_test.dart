import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/repeat_questions.dart';

/// When Loopd asks "Repeat?" (Phase 12, part 1, PR C). Shops and amounts are
/// made up. Today is Mon 14 Dec 2026.
void main() {
  final today = DateTime(2026, 12, 14);
  const bills = 'category-bills';
  const food = 'category-food';
  var id = 0;

  List<SpendingEntry> paid(String shop, List<(int, int, int)> days, List<int> rupees, {String category = bills}) => [
    for (final (i, (year, month, day)) in days.indexed)
      SpendingEntry(
        id: 'e-${id++}',
        isRefund: false,
        occurredAt: DateTime(year, month, day, 10),
        localDate: '',
        amountPaise: rupees[i % rupees.length] * 100,
        accountId: 'primary',
        accountName: 'Primary',
        merchant: shop,
        categoryId: category,
        method: PaymentMethod.upi,
      ),
  ];

  List<RepeatQuestion> ask(
    List<SpendingEntry> spending, {
    List<Task> tasks = const [],
    Set<String> never = const {},
    DateTime? on,
  }) => repeatQuestions(spending, tasks, never: never, today: on ?? today);

  Task payment(String title, {bool done = false, String? expense, String? of}) => Task(
    id: 't-$title-$done',
    title: title,
    details: '',
    due: DateTime(2026, 12, 20),
    minute: null,
    remind: null,
    repeat: TaskRepeat.none,
    doneAt: done ? today : null,
    repeatOf: of,
    createdAt: today,
    amountPaise: 100,
    expenseId: expense,
  );

  const monthly = [(2026, 10, 14), (2026, 11, 14), (2026, 12, 14)];

  test('three of the same amount a month apart: any category, every month', () {
    final question = ask(paid('Lakeflix', monthly, [199], category: food)).single;
    expect((question.repeat, question.next), (TaskRepeat.monthly, DateTime(2027, 1, 14)));
    expect((question.varies, question.amountPaise, question.categoryId), (false, 19900, food));
    expect(question.days, [for (final (y, m, d) in monthly) DateTime(y, m, d)]);
    expect(ask(paid('Lakeflix', monthly.sublist(1), [199])), isEmpty, reason: 'two a month apart are too few');
  });

  test('a day or two early or late is still every month, and 28 days is not', () {
    final late = ask(paid('Lakeflix', [(2026, 10, 13), (2026, 11, 15), (2026, 12, 14)], [199])).single;
    expect((late.repeat, late.next), (TaskRepeat.monthly, DateTime(2027, 1, 14)));
    final plan = ask(paid('Skytel', [(2026, 10, 19), (2026, 11, 16), (2026, 12, 14)], [289])).single;
    expect((plan.repeat, plan.every, plan.next), (TaskRepeat.days, 28, DateTime(2027, 1, 11)));
  });

  test('two of the same amount two months apart or more: only what is usually regular', () {
    final every84 = [(2026, 9, 21), (2026, 12, 14)];
    final question = ask(paid('Skytel', every84, [859])).single;
    expect((question.repeat, question.every, question.next), (TaskRepeat.days, 84, DateTime(2027, 3, 8)));
    expect(ask(paid('Skytel', every84, [859], category: food)), isEmpty);
    expect(ask(paid('Skytel', every84, [859, 899])), isEmpty, reason: 'two different amounts say nothing');
    expect(ask(paid('Skytel', [(2026, 11, 14), (2026, 12, 14)], [859])), isEmpty);

    final quarter = ask(paid('Health premium', [(2026, 9, 14), (2026, 12, 14)], [1140])).single;
    expect((quarter.repeat, quarter.every, quarter.next), (TaskRepeat.months, 3, DateTime(2027, 3, 14)));
    final year = ask(paid('Bike cover', [(2025, 12, 12), (2026, 12, 14)], [2100])).single;
    expect((year.repeat, year.next), (TaskRepeat.yearly, DateTime(2027, 12, 14)));
  });

  test('amounts that change: the middle of the last three, so one odd month does not mislead', () {
    final question = ask(paid('Green Gas', monthly, [210, 900, 225])).single;
    expect((question.varies, question.amountPaise), (true, 22500));
    expect(question.paid, [21000, 90000, 22500]);
    expect(ask(paid('Green Gas', monthly, [210, 900, 225], category: food)), isEmpty);

    final second = ask(paid('Water board', [(2026, 8, 14), (2026, 10, 14), (2026, 12, 14)], [300, 320, 310])).single;
    expect((second.repeat, second.every, second.amountPaise), (TaskRepeat.months, 2, 31000));
  });

  test('a shop where the owner buys other things too is not asked about', () {
    final gas = paid('Corner Store', monthly, [225]);
    expect(ask(gas), hasLength(1));
    expect(
      ask([
        ...gas,
        ...paid('Corner Store', [(2026, 12, 3)], [40]),
      ]),
      isEmpty,
    );
    expect(
      ask([
        ...gas,
        ...paid('Corner Store', [(2026, 10, 2)], [40]),
      ]),
      isEmpty,
      reason: 'just before them',
    );
    expect(
      ask([
        ...gas,
        ...paid('CORNER  store', [(2026, 12, 14)], [40]),
      ]),
      isEmpty,
      reason: 'however it is written',
    );
  });

  test('not one in the Agenda, closed by it, or answered No', () {
    final flix = paid('LAKEFLIX', monthly, [199]);
    expect(ask(flix), hasLength(1));
    expect(ask(flix, tasks: [payment('Lakeflix plan')]), isEmpty);
    expect(
      ask(
        flix,
        tasks: [payment('Films', done: true, expense: flix[1].id, of: 't-9')],
      ),
      isEmpty,
    );
    expect(ask(flix, never: {'lakeflix'}), isEmpty);
    expect(ask(flix, never: {'lakeflix plan'}), isEmpty, reason: 'stopped under the name the owner gave it');
    expect(ask(flix, never: {'skytel'}), hasLength(1));
  });

  test('not once the next one is long past, and the last paid comes first', () {
    final flix = paid('Lakeflix', monthly, [199]);
    expect(ask(flix, on: DateTime(2027, 1, 21)), hasLength(1));
    expect(ask(flix, on: DateTime(2027, 1, 22)), isEmpty);
    final gas = paid('Green Gas', [(2026, 10, 10), (2026, 11, 10), (2026, 12, 10)], [225]);
    expect(
      [
        for (final question in ask([...gas, ...flix])) question.name,
      ],
      ['Lakeflix', 'Green Gas'],
    );
  });
}
