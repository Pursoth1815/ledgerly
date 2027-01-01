import 'package:command_parser/command_parser.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/card_bills/card_bills.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/platform/usage_platform.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/core/wellbeing/screen_time.dart';
import 'package:loopd/features/capture/domain/capture_answer.dart';
import 'package:loopd/features/capture/domain/capture_reading.dart';
import 'package:loopd/features/capture/presentation/providers/capture_providers.dart';

import '../../support/fake_usage_platform.dart';

/// The answers to questions typed on the capture line (Phase 10, part 2,
/// mockups 12 and 12c), worked out from an in-memory database on Tue 17 Nov
/// 2026 at 10:00. Made-up names, accounts and amounts.
void main() {
  // Screen time listens for Loopd coming back to the screen.
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 11, 17, 10);
  late AppDatabase database;
  late LedgerEngine ledger;
  late ProviderContainer container;
  late String federal;
  late String kiwi;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    federal = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Federal Primary',
      bankName: 'Federal Bank',
      last4: '208',
      makeDefault: true,
    );
    kiwi = await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi card',
      bankName: 'YES Bank',
      last4: '7781',
      billDueDay: 22,
    );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        captureClockProvider.overrideWithValue(() => now),
        cardBillsProvider.overrideWithValue(CardBills(ledger, CaptureInboxEngine(database, ledger), clock: () => now)),
        usagePlatformProvider.overrideWithValue(FakeUsagePlatform(access: false)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  Future<CaptureAnswer> ask(String line) async {
    final words = await container.read(commandWordsProvider.future);
    final question = parseCommand(line, words, now: now);
    expect(question, isA<Question>(), reason: line);
    return container.read(captureAnswerProvider(question! as Question).future);
  }

  Future<void> lend(String person, int rupees, DateTime on) =>
      ledger.recordLoan(person: person, amountPaise: rupees * 100, fromAccountId: federal, occurredAt: on);

  Future<void> spend(int rupees, String category, DateTime on, {bool card = false, bool cash = false}) =>
      ledger.recordExpense(
        amountPaise: rupees * 100,
        method: card
            ? PaymentMethod.creditCard
            : cash
            ? PaymentMethod.cash
            : PaymentMethod.upi,
        fundingAccountId: card
            ? kiwi
            : cash
            ? SystemAccounts.cash
            : federal,
        categoryId: category,
        occurredAt: on,
      );

  group('anything pending in review', () {
    test('nothing', () async {
      expect((await ask('is there anything pending in review')).big, 'Nothing to review');
    });

    test('the payments waiting, with their amounts', () {
      InboxItem item(String id, InboxKind kind, int rupees, {String? payee}) => InboxItem(
        id: id,
        kind: kind,
        amountPaise: rupees * 100,
        occurredAt: now,
        receivedAt: now,
        transactionId: id,
        payee: payee,
      );
      final answer = CaptureAnswer.toReview(
        InboxView(
          items: [
            item('a', InboxKind.spend, 250, payee: 'Kumar Stores'),
            item('b', InboxKind.moneyIn, 2000),
          ],
        ),
        now: now,
      );
      expect((answer.big, answer.small), ('2 waiting for review', '2 payments'));
      expect([for (final row in answer.rows) '${row.left} ${row.right}'], ['Kumar Stores ₹250', 'From Unknown ₹2,000']);
    });
  });

  group('who owes me', () {
    test('nobody', () async {
      final answer = await ask('who owes me');
      expect(answer.big, 'Nobody owes you');
    });

    test('each friend, the largest first, and one friend by name', () async {
      await lend('Arun', 2000, DateTime(2026, 10, 20));
      await lend('Arun', 1500, DateTime(2026, 11, 1));
      await lend('Karthik Raj', 2000, DateTime(2026, 11, 2));
      await lend('Divya', 1500, DateTime(2026, 11, 3));
      final divya = (await ledger.lending()).people.firstWhere((person) => person.name == 'Divya');
      await ledger.recordRepayment(
        personId: divya.id,
        amountPaise: 80000,
        toAccountId: federal,
        occurredAt: DateTime(2026, 11, 10),
      );
      final all = await ask('Who owes me?');
      expect(all.big, '₹6,200 with 3 friends');
      expect(all.small, 'Arun ₹3,500 · Karthik Raj ₹2,000 · Divya ₹700');

      final arun = await ask('what does arun owe');
      expect(arun.big, 'Arun owes ₹3,500');
      expect(arun.small, '2 loans · nothing back yet');

      final byPerson = await ask('lending by person');
      expect(byPerson.big, '₹6,200 with 3 friends');
      expect(byPerson.small, '4 loans still open');
      expect(byPerson.rows, const [
        CaptureAnswerRow('Arun', '2 loans · nothing back yet', '₹3,500', CaptureTone.lending),
        CaptureAnswerRow('Karthik Raj', 'Lent 2 Nov · nothing back yet', '₹2,000', CaptureTone.lending),
        CaptureAnswerRow('Divya', 'Paid back ₹800 of ₹1,500', '₹700', CaptureTone.lending),
      ]);
    });
  });

  group('next trip', () {
    test('none', () async {
      expect((await ask('next trip')).big, 'No trips coming up');
    });

    test('the soonest still to come, with its seat', () async {
      final travel = container.read(travelEngineProvider);
      await travel.add(
        TripInput(
          kind: TripKind.train,
          planned: false,
          from: 'MS',
          to: 'CBE',
          date: DateTime(2026, 11, 10),
          departMinute: 22 * 60,
        ),
      );
      await travel.add(
        TripInput(
          kind: TripKind.train,
          planned: false,
          from: 'MS',
          to: 'TPJ',
          date: DateTime(2026, 11, 19),
          departMinute: 23 * 60 + 30,
          number: '12653',
          coach: 'S7',
          seat: '80',
          berth: 'UB',
        ),
      );
      final answer = await ask('when is my train?');
      expect(answer.big, 'Thu 19 Nov · 23:30');
      expect(answer.small, 'Train 12653 · MS → TPJ · S7 / 80 / UB');
    });
  });

  test('spent this month, by method, and on one category', () async {
    await spend(250, 'category-food', DateTime(2026, 11, 3, 13));
    await spend(130, 'category-food', DateTime(2026, 11, 16, 9), cash: true);
    await spend(1400, 'category-shopping', DateTime(2026, 11, 12, 18), card: true);
    await spend(990, 'category-shopping', DateTime(2026, 10, 30, 18));

    final month = await ask('Spent this month');
    expect(month.big, '₹1,780 in November');
    expect(month.small, 'UPI ₹250 · Credit Card ₹1,400 · Cash ₹130');

    final food = await ask('how much did I spend on food this month');
    expect(food.big, '₹380 in November');
    expect(food.small, 'Food · 2 expenses');

    expect((await ask('spent cash yesterday')).big, '₹130 yesterday');
    expect((await ask('spending last month')).big, '₹990 in October');
    final card = await ask('spent on kiwi card in november');
    expect(card.big, '₹1,400 in November');
    expect(card.small, 'Kiwi card · 1 expense');
    expect((await ask('spent on fuel')).small, 'No Fuel expenses');
  });

  test('month so far: the top three categories and the rest', () async {
    await spend(600, 'category-shopping', DateTime(2026, 11, 2));
    await spend(400, 'category-food', DateTime(2026, 11, 3));
    await spend(300, 'category-travel', DateTime(2026, 11, 4), card: true);
    await spend(130, 'category-fuel', DateTime(2026, 11, 5));
    await spend(70, 'category-health', DateTime(2026, 11, 6));
    final answer = await ask('month so far');
    expect(answer.big, '₹1,500 in November');
    expect(answer.small, '17 days so far · UPI ₹1,200 · Credit Card ₹300');
    expect(answer.rows, const [
      CaptureAnswerRow('Shopping', '1 expense', '₹600', CaptureTone.money),
      CaptureAnswerRow('Food', '1 expense', '₹400', CaptureTone.money),
      CaptureAnswerRow('Travel', '1 expense', '₹300', CaptureTone.money),
      CaptureAnswerRow('Everything else', '2 expenses', '₹200', CaptureTone.money),
    ]);
  });

  test('tasks today: overdue first, then today', () async {
    final tasks = container.read(tasksEngineProvider);
    await tasks.add(TaskInput(title: 'Call electrician', due: DateTime(2026, 11, 17), minute: 18 * 60));
    await tasks.add(TaskInput(title: 'Pay rent', due: DateTime(2026, 11, 14)));
    await tasks.add(TaskInput(title: 'Renew insurance', due: DateTime(2026, 11, 21)));
    final answer = await ask('tasks today');
    expect(answer.big, '2 tasks left today');
    expect(answer.small, '1 overdue');
    expect(answer.rows, const [
      CaptureAnswerRow('Pay rent', 'Overdue · Sat 14 Nov', 'Any time', CaptureTone.task),
      CaptureAnswerRow('Call electrician', 'Today · task', '18:00', CaptureTone.task),
    ]);
  });

  test('week ahead: tasks, tickets and card bills, by day and time', () async {
    final tasks = container.read(tasksEngineProvider);
    await tasks.add(TaskInput(title: 'Call electrician', due: DateTime(2026, 11, 17), minute: 18 * 60));
    await tasks.add(TaskInput(title: 'Renew insurance', due: DateTime(2026, 11, 21)));
    await tasks.add(TaskInput(title: 'Too far', due: DateTime(2026, 11, 24)));
    await container
        .read(travelEngineProvider)
        .add(
          TripInput(
            kind: TripKind.train,
            planned: false,
            from: 'MS',
            to: 'TPJ',
            date: DateTime(2026, 11, 19),
            departMinute: 23 * 60 + 30,
            number: '12653',
            coach: 'S7',
            seat: '80',
            berth: 'UB',
          ),
        );
    // The card has no due date, so this bill is paid by its billing date,
    // Sun 22 Nov.
    await spend(1424, 'category-shopping', DateTime(2026, 11, 5), card: true);

    final answer = await ask('week ahead');
    expect(answer.big, 'Your week ahead');
    expect(answer.small, 'Tue 17 to Mon 23 Nov · 4 things');
    expect(answer.rows, const [
      CaptureAnswerRow('Call electrician', 'Today · task', '18:00', CaptureTone.task),
      CaptureAnswerRow('Train 12653 · MS → TPJ', 'Thu 19 Nov · S7 / 80 / UB', '23:30', CaptureTone.travel),
      CaptureAnswerRow('Renew insurance', 'Sat 21 Nov · task', 'Any time', CaptureTone.task),
      CaptureAnswerRow('Kiwi card bill', 'Sun 22 Nov · due', '₹1,424', CaptureTone.card),
    ]);
  });

  group('screen time', () {
    test('off', () async {
      expect((await ask('screen time')).big, 'Screen time is off');
    });

    test('today, unlocks and the daily average', () {
      UsageDay day(int daysAgo, int minutes, int unlocks) => UsageDay(
        day: DateTime(2026, 11, 17 - daysAgo),
        hours: [
          Duration(minutes: minutes),
          for (var h = 1; h < 24; h++) Duration.zero,
        ],
        unlocks: unlocks,
        apps: const [],
      );
      final time = ScreenTime(now: now, days: [for (var i = 6; i >= 0; i--) day(i, i == 0 ? 192 : 150, 42)]);
      final answer = CaptureAnswer.screenTime(time);
      expect(answer.big, '3 h 12 m today');
      expect(answer.small, '42 unlocks · Daily average 2 h 36 m');
    });
  });

  test('a question takes its module colour', () {
    expect(CaptureReading.toneOf(const OwedQuestion()), CaptureTone.lending);
    expect(CaptureReading.toneOf(const NextTripQuestion()), CaptureTone.travel);
    expect(CaptureReading.toneOf(const SummaryQuestion(Summary.monthSoFar)), CaptureTone.money);
    expect(CaptureReading.toneOf(const TasksTodayQuestion()), CaptureTone.task);
    expect(CaptureReading.toneOf(const ScreenTimeQuestion()), CaptureTone.wellbeing);
  });
}
