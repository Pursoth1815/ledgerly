import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/paid_expenses.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/repeat_questions.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

/// Debits the bank says are still to come, and "Repeat?" with its answers, in
/// the saved data (Phase 12, part 1, PR C). Everything is made up. Today is
/// Mon 14 Dec 2026.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TasksEngine tasks;
  late LedgerEngine ledger;
  late PaidExpenses paid;
  late CaptureInboxEngine inbox;
  late DateTime now;

  setUp(() async {
    now = DateTime(2026, 12, 14, 9);
    db = AppDatabase(NativeDatabase.memory());
    tasks = TasksEngine(db, clock: () => now);
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    paid = PaidExpenses(tasks, ledger);
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
  });
  tearDown(() async {
    expect(await ledger.healthCheck(), isEmpty);
    await db.close();
  });

  /// The bank's message; [due] as it writes it.
  Future<IngestReport> tell(String shop, String amount, String due, {String reference = 'AbCdEf1234'}) => inbox.ingest([
    IncomingSms(
      address: 'AX-ICICIT-S',
      body:
          'Payment of INR $amount towards Merchant $shop to be debited from ICICI Bank Credit Card 7781, as per '
          'Standing Instruction $reference, is due by $due. To cancel this debit, visit the bank.',
      receivedAt: now,
    ),
  ]);

  Future<String> spend(String shop, int rupees, DateTime day, {String category = 'category-subscriptions'}) =>
      ledger.recordExpense(
        amountPaise: rupees * 100,
        method: PaymentMethod.cash,
        fundingAccountId: SystemAccounts.cash,
        categoryId: category,
        occurredAt: day,
        merchant: shop,
      );

  Future<String> payment(String title, int rupees, DateTime due, {TaskRepeat repeat = TaskRepeat.monthly}) =>
      tasks.add(TaskInput(title: title, due: due, repeat: repeat, amountPaise: rupees * 100));

  Future<List<Task>> open() async => [
    for (final task in await paid.agenda())
      if (!task.isDone) task,
  ];
  Future<int> ahead() async => TaskLists.sumAhead(TaskLists.paymentsAhead(await paid.agenda(), now, days: 30));

  group("the bank's row", () {
    test('is information: a row in the Agenda, no money, nothing to review, no reminder', () async {
      final report = await tell('Lake Play', '640.00', '18/12/2026');
      expect((report.added, report.skipped), (0, 1));
      expect(await inbox.pending(), isEmpty);
      final row = (await open()).single;
      expect((row.title, row.amountText, row.due, row.isFromBank), ('Lake Play', '₹640', DateTime(2026, 12, 18), true));
      expect(row.remind, isNull);
      expect(await tasks.tasks(), isEmpty, reason: 'reminders read these, and it is not one');
      expect((await ledger.spending(DateTime(2026), DateTime(2028))).totalPaise, 0);
      expect(await ahead(), 64000);
    });

    test('told again, it stays one row and takes the later amount and date', () async {
      await tell('Lake Play', '640.00', '18/12/2026');
      await tell('Lake Play', '640.00', '18/12/2026');
      now = DateTime(2026, 12, 15, 9);
      await tell('LAKE PLAY', '690.00', '19/12/2026');
      final row = (await open()).single;
      expect((row.title, row.shownPaise, row.due), ('Lake Play', 69000, DateTime(2026, 12, 19)));
      // Another standing instruction, and the next month, are their own.
      await tell('Lake Play', '99.00', '18/12/2026', reference: 'ZyXwVu9876');
      await tell('Lake Play', '640.00', '18/01/2027');
      expect(await open(), hasLength(3));
    });

    test('its message read again after it was paid does not bring it back', () async {
      await tell('Lake Play', '640.00', '16/12/2026');
      await spend('Lake Play', 640, DateTime(2026, 12, 16, 8));
      expect(await open(), isEmpty);
      await tell('Lake Play', '640.00', '16/12/2026');
      expect(await open(), isEmpty);
    });

    test('goes with the expense that pays it, and counts once', () async {
      await tell('Lake Play', '640.00', '14/12/2026');
      expect(TaskLists.sum(TaskLists.toPay(await paid.agenda(), now)), 64000);
      final expense = await spend('LAKEPLAY MEDIA', 640, now);
      expect(await open(), isEmpty, reason: 'the same amount on its day, however the shop is written');
      expect((await ledger.spending(DateTime(2026, 12), DateTime(2027))).totalPaise, 64000);
      await ledger.delete(expense);
      expect(await open(), hasLength(1));
      await spend('Lake Play', 639, now);
      expect(await open(), hasLength(1), reason: 'another amount');
    });

    test('one that never comes leaves after three days', () async {
      await tell('Lake Play', '640.00', '14/12/2026');
      for (final (day, shown) in [(15, 1), (17, 1), (18, 0)]) {
        now = DateTime(2026, 12, day, 9);
        final all = await paid.agenda();
        expect(TaskLists.notSeen(all, now), hasLength(shown), reason: '$day Dec');
        expect(TaskLists.due(all, now), shown);
      }
      // An old message read later does not make a row.
      await tell('Green Gas', '225.00', '14/12/2026');
      expect((await open()).where((task) => task.title == 'Green Gas'), isEmpty);
    });

    test('a debit already in the Agenda shows on that payment, for this time only', () async {
      final id = await payment('Lake Play plan', 590, DateTime(2026, 12, 18));
      await tell('Lake Play', '640.00', '19/12/2026');
      final row = (await open()).single;
      expect((row.id, row.due, row.isFromBank), (id, DateTime(2026, 12, 18), false));
      expect((row.amountPaise, row.shownPaise, row.overUsualPaise, row.amountText), (59000, 64000, 5000, '₹640'));
      expect(await ahead(), 64000);

      // Paid as the bank said: closed at once, and usual stays usual.
      now = DateTime(2026, 12, 18, 10);
      await spend('Lake Play', 640, now);
      await paid.sync();
      final next = (await open()).single;
      expect((next.due, next.shownPaise, next.amountVaries, next.bank), (DateTime(2027, 1, 18), 59000, false, null));
    });

    test('a skipped payment takes its debit with it', () async {
      final id = await payment('Lake Play', 640, DateTime(2026, 12, 18));
      await tell('Lake Play', '640.00', '18/12/2026');
      await tasks.skip(id);
      expect((await open()).single.due, DateTime(2027, 1, 18));
    });

    test('added as a payment it is one row, and comes back if that is deleted', () async {
      await tell('Lake Play', '640.00', '18/12/2026');
      final bank = (await open()).single.bank!;
      final id = await tasks.add(
        TaskInput(title: 'Films', due: bank.due, repeat: TaskRepeat.monthly, amountPaise: bank.amountPaise),
        from: bank,
      );
      final row = (await open()).single;
      expect((row.id, row.title, row.shopKey, row.isFromBank), (id, 'Films', 'lake play', false));
      expect(await ahead(), 64000);
      final gone = await tasks.delete(id);
      expect((await open()).single.isFromBank, isTrue);
      await tasks.restore(gone);
      expect((await open()).single.id, id);

      // Its expense closes it, whatever the owner called it.
      now = DateTime(2026, 12, 18, 10);
      await spend('Lake Play', 640, now);
      await paid.sync();
      expect((await open()).single.due, DateTime(2027, 1, 18));
    });
  });

  group('"Repeat?"', () {
    Future<void> months(String shop, List<int> rupees, {int day = 14}) async {
      for (final (i, amount) in rupees.indexed) {
        await spend(shop, amount, DateTime(2026, 10 + i, day, 8));
      }
    }

    Future<RepeatQuestion?> ask() => paid.repeatQuestion(taskDay(now));

    test('Yes adds the payment with its category and reminder; Undo asks again', () async {
      await months('Lakeflix', [199, 199, 199]);
      final question = (await ask())!;
      final id = await tasks.addRepeat(question);
      expect(await tasks.addRepeat(question), id, reason: 'a double tap adds one');
      final added = (await open()).single;
      expect((added.title, added.due, added.repeat), ('Lakeflix', DateTime(2027, 1, 14), TaskRepeat.monthly));
      expect((added.amountText, added.categoryId), ('₹199', 'category-subscriptions'));
      expect((added.remind, added.minute), (TaskRemind.atTime, 9 * 60));
      expect(await ask(), isNull);
      await paid.sync();
      expect((await open()).single.due, DateTime(2027, 1, 14), reason: 'the expenses before it do not close it');

      await tasks.undoRepeat(id, question.shopKey);
      expect(await tasks.tasks(), isEmpty);
      expect((await ask())?.shopKey, question.shopKey);
      expect((await tasks.repeatAnswers()).today, 0);
    });

    test('No is for good, and Undo takes it back', () async {
      await months('Lakeflix', [199, 199, 199]);
      await tasks.refuseRepeat('lakeflix');
      expect(await ask(), isNull);
      now = DateTime(2027, 1, 14, 9);
      await spend('Lakeflix', 199, now);
      expect(await ask(), isNull);
      await tasks.undoRefuseRepeat('lakeflix');
      expect((await ask())?.name, 'Lakeflix');
    });

    test('three a day, with Yes and No counted and Undo not', () async {
      for (final shop in ['Lakeflix', 'Skytel', 'Green Gas', 'Hill Club', 'City Gym']) {
        await months(shop, [199, 199, 199]);
      }
      final first = (await ask())!;
      await tasks.undoRepeat(await tasks.addRepeat(first), first.shopKey);
      expect((await ask())!.shopKey, first.shopKey);
      final asked = <String>{};
      for (final yes in [true, false, true]) {
        final question = (await ask())!;
        asked.add(question.shopKey);
        yes ? await tasks.addRepeat(question) : await tasks.refuseRepeat(question.shopKey);
      }
      expect(asked, hasLength(3));
      expect(await ask(), isNull);
      now = DateTime(2026, 12, 15, 9);
      expect(asked, isNot(contains((await ask())!.shopKey)));
    });

    test('a payment stopped or deleted is not asked about; its Undo allows it again', () async {
      await months('Lakeflix', [199, 199, 199]);
      final id = await payment('Lakeflix', 199, DateTime(2027, 1, 14));
      final before = await tasks.stopRepeating(id);
      await tasks.skip(id);
      expect(await ask(), isNull);
      await tasks.undoTick(TaskTick(taskId: id));
      await tasks.undoStop(before);
      expect((await tasks.repeatAnswers()).never, isEmpty);

      final gone = await tasks.delete(id);
      expect(await ask(), isNull);
      expect((await tasks.repeatAnswers()).today, 0, reason: 'nothing was asked');
      await tasks.restore(gone);
      expect((await tasks.repeatAnswers()).never, isEmpty);
    });

    test('an amount that changes keeps the middle of the last three, one odd month or not', () async {
      await months('Green Gas', [210, 225, 230]);
      final question = (await ask())!;
      expect(question.amountPaise, 22500);
      final id = await tasks.addRepeat(question);
      expect((await open()).single.amountText, 'about ₹225');
      expect(await ahead(), 0, reason: 'due 14 Jan, 31 days on');

      // An odd month: 900 is noted, and the next is still about 230.
      now = DateTime(2027, 1, 14, 10);
      final odd = await spend('Green Gas', 900, now);
      await paid.sync();
      final asked = (await paid.watchQuestion().first)!;
      expect(asked.only?.id, id);
      await paid.accept(asked.only!, asked.expense);
      var next = (await open()).single;
      expect((next.due, next.amountText, next.overUsualPaise), (DateTime(2027, 2, 14), 'about ₹230', 0));
      await ledger.delete(odd);
      await paid.sync();
      next = (await open()).single;
      expect((next.due, next.amountText), (DateTime(2027, 1, 14), 'about ₹225'));
    });
  });

  group('which card or account pays it (47)', () {
    PaidFrom card(String name, String? last4) => (name: name, last4: last4, isCard: true);
    Future<PaidFrom?> from(String title) async => (await open()).singleWhere((task) => task.title == title).paidFrom;
    Future<String> account(AccountKind kind, String name, String last4, {String bank = 'ICICIT'}) =>
        ledger.addAccount(kind: kind, name: name, bankCode: bank, last4: last4);
    Future<void> pay(String shop, String account, PaymentMethod method, DateTime day) => ledger.recordExpense(
      amountPaise: 64000,
      method: method,
      fundingAccountId: account,
      categoryId: 'category-fun',
      occurredAt: day,
      merchant: shop,
    );

    test("the bank's row names its card, by the owner's name once it is saved", () async {
      await tell('Lake Play', '640.00', '20/12/2026');
      expect(await from('Lake Play'), card('ICICI card', '7781'));
      // The same digits at another bank, and a bank account, are not it.
      await account(AccountKind.creditCard, 'Blue', '7781', bank: 'HDFCBK');
      await account(AccountKind.bank, 'Salary', '7782');
      expect(await from('Lake Play'), card('ICICI card', '7781'));
    });

    test('a saved card shows its own name, and a shop paid before its category', () async {
      final coral = await account(AccountKind.creditCard, 'Daily card', '7781');
      await pay('Lake Play', coral, PaymentMethod.creditCard, now.subtract(const Duration(days: 40)));
      await tell('Lake Play', '640.00', '20/12/2026');
      final row = (await open()).single;
      expect((row.paidFrom, row.categoryId), (card('Daily card', '7781'), 'category-fun'));
    });

    test("told before the digits were kept: the bank's only card, or just its bank", () async {
      await tasks.noteBankDebit(
        name: 'Lake Play',
        amountPaise: 64000,
        due: DateTime(2026, 12, 20),
        toldAt: now,
        cardCode: 'ICICIT',
      );
      await account(AccountKind.creditCard, 'Daily card', '7781');
      expect(await from('Lake Play'), card('Daily card', '7781'));
      await account(AccountKind.creditCard, 'Travel card', '4417');
      expect(await from('Lake Play'), card('ICICI card', null));
    });

    test('a payment shows what paid it last; cash, a removed account or nothing known shows nothing', () async {
      final due = DateTime(2026, 12, 20);
      final coral = await account(AccountKind.creditCard, 'Daily card', '4417');
      final salary = await account(AccountKind.bank, 'Salary', '2210', bank: 'HDFCBK');
      final id = await payment('Lakeflix', 640, due);
      expect(await from('Lakeflix'), isNull);
      await pay('Lakeflix', coral, PaymentMethod.creditCard, now.subtract(const Duration(days: 60)));
      final known = (await open()).single;
      expect((known.paidFrom, known.categoryId), (card('Daily card', '4417'), 'category-fun'));
      expect((await tasks.task(id))!.categoryId, isNull, reason: 'shown, not saved');

      final expense = await tasks.linkExpense(id);
      await ledger.recordExpense(
        id: expense,
        amountPaise: 64000,
        method: PaymentMethod.upi,
        fundingAccountId: salary,
        categoryId: 'category-fun',
        occurredAt: now,
      );
      await paid.sync();
      expect(await from('Lakeflix'), (name: 'Salary', last4: '2210', isCard: false));
      await ledger.removeAccount(salary);
      expect(await from('Lakeflix'), isNull);

      await payment('Skytel', 859, due);
      await spend('Skytel', 859, now.subtract(const Duration(days: 30)));
      expect(await from('Skytel'), isNull);
    });
  });
}
