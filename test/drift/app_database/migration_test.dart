// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/planner/planner_types.dart';
import 'package:loopd/core/planner/tasks_engine.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Version 1 had no tables, so v1 to v2 has no data to preserve. Add a
  // data-integrity test for any later step that changes existing tables.

  test(
    '5 to 6 gives every category its own colour and icon, keeping the rest',
    () async {
      final schema = await verifier.schemaAt(5);
      final raw = schema.rawDatabase;
      // The twelve version 5 defaults (shared colours), plus two added while
      // testing Part 4 with a colour and an icon a default already had.
      const v5 = [
        ('category-food', 'Food', 0, 'food'),
        ('category-snacks', 'Snacks', 1, 'snack'),
        ('category-groceries', 'Groceries', 2, 'grocery'),
        ('category-travel', 'Travel', 3, 'bus'),
        ('category-shopping', 'Shopping', 4, 'bag'),
        ('category-bills', 'Bills', 5, 'bill'),
        ('category-health', 'Health', 6, 'health'),
        ('category-fuel', 'Fuel', 7, 'fuel'),
        ('category-fun', 'Fun', 1, 'star'),
        ('category-rent', 'Rent', 3, 'home'),
        ('category-subscriptions', 'Subscriptions', 4, 'repeat'),
        ('category-gifts', 'Gifts', 0, 'gift'),
        ('mine-coffee', 'Coffee', 2, 'snack'),
        ('mine-pets', 'Pets', 7, 'star'),
      ];
      for (final (i, (id, name, colour, icon)) in v5.indexed) {
        raw.execute(
          "INSERT INTO accounts (id, kind, name, is_default, created_at) VALUES (?, 'category', ?, 0, 0)",
          [id, name],
        );
        raw.execute(
          'INSERT INTO categories (account_id, colour, icon, sort_order) VALUES (?, ?, ?, ?)',
          [id, colour, icon, i],
        );
      }

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 6);
      final rows = await db
          .customSelect(
            'SELECT account_id, colour, icon, sort_order FROM categories',
          )
          .get();
      final looks = {
        for (final row in rows)
          row.read<String>('account_id'): (
            row.read<int>('colour'),
            row.read<String>('icon'),
          ),
      };
      await db.close();

      expect(looks, hasLength(14), reason: 'every row is kept');
      expect(
        looks.values.map((l) => l.$1).toSet(),
        hasLength(14),
        reason: 'no shared colour',
      );
      expect(
        looks.values.map((l) => l.$2).toSet(),
        hasLength(14),
        reason: 'no shared icon',
      );
      expect(looks['category-food'], (
        0,
        'food',
      ), reason: 'unshared defaults keep their looks');
      expect(looks['category-fun'], (12, 'star'));
      expect(looks['category-rent'], (10, 'home'));
      expect(looks['category-subscriptions'], (8, 'repeat'));
      expect(looks['category-gifts'], (9, 'gift'));
      expect(looks['mine-coffee'], (
        11,
        'phone',
      ), reason: 'an added one gives way to the first free ones');
      expect(looks['mine-pets'], (13, 'car'));
    },
  );

  test('15 to 16 keeps every trip and gives none an arrival time', () async {
    final schema = await verifier.schemaAt(15);
    schema.rawDatabase.execute(
      'INSERT INTO trips (id, kind, planned, from_place, to_place, travel_date, depart_minute, reference, created_at, updated_at) '
      "VALUES ('trip-1', 'train', 0, 'MS', 'TPJ', '2026-11-19', 1410, '4100000001', 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 16);
    final row = await db
        .customSelect(
          'SELECT from_place, depart_minute, reference, arrive_minute FROM trips',
        )
        .getSingle();
    expect(row.data, {
      'from_place': 'MS',
      'depart_minute': 1410,
      'reference': '4100000001',
      'arrive_minute': null,
    });
    await db.close();
  });

  test('16 to 17 keeps every trip and gives none a ticket file', () async {
    final schema = await verifier.schemaAt(16);
    schema.rawDatabase.execute(
      'INSERT INTO trips (id, kind, planned, from_place, to_place, travel_date, depart_minute, arrive_minute, created_at, updated_at) '
      "VALUES ('trip-1', 'train', 0, 'MS', 'TPJ', '2026-11-19', 1410, 300, 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 17);
    final row = await db
        .customSelect(
          'SELECT from_place, arrive_minute, file_id, file_kind, file_pages, crypto_format FROM trips',
        )
        .getSingle();
    expect(row.data, {
      'from_place': 'MS',
      'arrive_minute': 300,
      'file_id': null,
      'file_kind': null,
      'file_pages': null,
      'crypto_format': null,
    });
    await db.close();
  });

  test("17 to 18 moves a train's berth out of its seat, and leaves a bus seat alone", () async {
    final schema = await verifier.schemaAt(17);
    schema.rawDatabase.execute(
      'INSERT INTO trips (id, kind, planned, from_place, to_place, travel_date, depart_minute, seat, created_at, updated_at) '
      "VALUES ('train-1', 'train', 0, 'MS', 'TPJ', '2026-11-19', 1410, '80', 0, 0), "
      "('bus-1', 'bus', 0, 'Trichy', 'Chennai', '2026-11-21', 1290, '14', 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 18);
    final rows = await db
        .customSelect('SELECT id, seat, berth FROM trips ORDER BY id')
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {'id': 'bus-1', 'seat': '14', 'berth': null},
        {'id': 'train-1', 'seat': null, 'berth': '80'},
      ],
    );
    await db.close();
  });

  test("27 to 28 moves a train's seat number out of its berth, and a waiting ticket's seat", () async {
    final schema = await verifier.schemaAt(27);
    schema.rawDatabase.execute(
      'INSERT INTO trips (id, kind, planned, from_place, to_place, travel_date, depart_minute, seat, berth, created_at, updated_at) '
      "VALUES ('train-1', 'train', 0, 'MS', 'TPJ', '2026-11-19', 1410, NULL, '80', 0, 0), "
      "('train-2', 'train', 0, 'MS', 'TPJ', '2026-11-20', 1410, NULL, 'UB', 0, 0), "
      "('train-3', 'train', 0, 'MS', 'TPJ', '2026-11-21', 1410, '12', '80', 0, 0), "
      "('bus-1', 'bus', 0, 'Trichy', 'Chennai', '2026-11-21', 1305, '5LB', NULL, 0, 0)",
    );
    schema.rawDatabase.execute(
      'INSERT INTO ticket_drafts (id, identity, source, received_at, kind, reference, coach, berth, seat_status, status, created_at, updated_at) '
      "VALUES ('t-1', 'id-1', 'sms', 0, 'train', '4100000001', 'S7', '80', NULL, 'pending', 0, 0), "
      "('t-2', 'id-2', 'sms', 0, 'bus', 'T00000000', NULL, '5LB', NULL, 'pending', 0, 0), "
      "('t-3', 'id-3', 'sms', 0, 'train', '4100000002', NULL, NULL, 'WL 9', 'pending', 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 28);
    final trips = await db
        .customSelect('SELECT id, seat, berth FROM trips ORDER BY id')
        .get();
    expect(
      [for (final row in trips) row.data],
      [
        {'id': 'bus-1', 'seat': '5LB', 'berth': null},
        {'id': 'train-1', 'seat': '80', 'berth': null},
        {'id': 'train-2', 'seat': null, 'berth': 'UB'},
        {'id': 'train-3', 'seat': '12', 'berth': '80'},
      ],
    );
    final drafts = await db
        .customSelect(
          'SELECT id, coach, seat, berth, seat_status FROM ticket_drafts ORDER BY id',
        )
        .get();
    expect(
      [for (final row in drafts) row.data],
      [
        {
          'id': 't-1',
          'coach': 'S7',
          'seat': '80',
          'berth': null,
          'seat_status': null,
        },
        {
          'id': 't-2',
          'coach': null,
          'seat': '5LB',
          'berth': null,
          'seat_status': null,
        },
        {
          'id': 't-3',
          'coach': null,
          'seat': null,
          'berth': null,
          'seat_status': 'WL 9',
        },
      ],
    );
    await db.close();
  });

  test('28 to 29 keeps every account, transaction and posting, and allows debts', () async {
    final schema = await verifier.schemaAt(28);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO accounts (id, kind, name, bank_name, bank_code, last4, is_default, created_at) '
      "VALUES ('bank-1', 'bank', 'Primary', 'Federal Bank', 'FEDBNK', '2210', 1, 0), "
      "('loan-1', 'loan', 'Loan', NULL, NULL, NULL, 0, 0)",
    );
    raw.execute(
      "INSERT INTO people (id, name, created_at) VALUES ('p-1', 'Arun', 0)",
    );
    raw.execute(
      "INSERT INTO loans (account_id, person_id) VALUES ('loan-1', 'p-1')",
    );
    raw.execute(
      'INSERT INTO ledger_transactions (id, kind, payment_method, occurred_at, local_date, merchant, revision, created_at, updated_at) '
      "VALUES ('t-1', 'loan', 'upi', 0, '2026-12-03', 'Bike repair', 1, 0, 0)",
    );
    raw.execute(
      'INSERT INTO postings (id, transaction_id, account_id, amount_paise) '
      "VALUES ('p-a', 't-1', 'loan-1', 240000), ('p-b', 't-1', 'bank-1', -240000)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 29);
    final accounts = await db
        .customSelect('SELECT id, kind, last4 FROM accounts ORDER BY id')
        .get();
    expect(
      [for (final row in accounts) row.data],
      [
        {'id': 'bank-1', 'kind': 'bank', 'last4': '2210'},
        {'id': 'loan-1', 'kind': 'loan', 'last4': null},
      ],
    );
    final transactions = await db
        .customSelect('SELECT id, kind, merchant FROM ledger_transactions')
        .get();
    expect(
      [for (final row in transactions) row.data],
      [
        {'id': 't-1', 'kind': 'loan', 'merchant': 'Bike repair'},
      ],
    );
    final postings = await db
        .customSelect(
          'SELECT account_id, amount_paise FROM postings ORDER BY id',
        )
        .get();
    expect(
      [for (final row in postings) row.data],
      [
        {'account_id': 'loan-1', 'amount_paise': 240000},
        {'account_id': 'bank-1', 'amount_paise': -240000},
      ],
    );
    await db.customStatement(
      "INSERT INTO accounts (id, kind, name, is_default, created_at) VALUES ('debt-1', 'debt', 'Debt', 0, 0)",
    );
    await db.customStatement(
      'INSERT INTO ledger_transactions (id, kind, payment_method, occurred_at, local_date, revision, created_at, updated_at) '
      "VALUES ('t-2', 'borrow', 'upi', 0, '2026-12-05', 1, 0, 0), "
      "('t-3', 'pay_back', 'upi', 0, '2026-12-12', 1, 0, 0)",
    );
    await db.close();
  });

  test('29 to 30 keeps every transaction, none of them split', () async {
    final schema = await verifier.schemaAt(29);
    schema.rawDatabase.execute(
      'INSERT INTO ledger_transactions (id, kind, payment_method, occurred_at, local_date, merchant, revision, created_at, updated_at) '
      "VALUES ('t-1', 'expense', 'upi', 0, '2026-12-12', 'Saravana Bhavan', 1, 0, 0), "
      "('t-2', 'loan', 'upi', 0, '2026-12-12', 'Bike repair', 1, 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 30);
    final rows = await db
        .customSelect(
          'SELECT id, merchant, split_of FROM ledger_transactions ORDER BY id',
        )
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {'id': 't-1', 'merchant': 'Saravana Bhavan', 'split_of': null},
        {'id': 't-2', 'merchant': 'Bike repair', 'split_of': null},
      ],
    );
    await db.customStatement(
      "UPDATE ledger_transactions SET split_of = 't-1' WHERE id = 't-2'",
    );
    await db.close();
  });

  test(
    '31 to 33 keeps every task and payment, with nothing learnt yet',
    () async {
      final schema = await verifier.schemaAt(31);
      schema.rawDatabase.execute(
        'INSERT INTO tasks (id, title, details, due_date, due_minute, remind, repeat, repeat_every, repeat_day, done_at, amount_paise, category_id, expense_id, repeat_of, created_at, updated_at) VALUES '
        "('t-1', 'Call electrician', 'Fan', '2026-12-15', 1080, 'at_time', 'none', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, 2), "
        "('t-2', 'Skytel recharge', '', '2027-02-07', 540, 'at_time', 'days', 84, NULL, NULL, 85900, 'category-bills', NULL, NULL, 1, 2), "
        "('t-3', 'Skytel recharge', '', '2026-11-15', NULL, NULL, 'none', NULL, NULL, 5, 85900, 'category-bills', 'e-1', 't-2', 1, 2)",
      );
      const old =
          'SELECT id, title, details, due_date, due_minute, remind, repeat, repeat_every, repeat_day, done_at, amount_paise, category_id, expense_id, repeat_of, created_at, updated_at '
          'FROM tasks ORDER BY id';
      final before = [
        for (final row in schema.rawDatabase.select(old))
          Map<String, Object?>.of(row),
      ];
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 33);
      expect([
        for (final row in await db.customSelect(old).get()) row.data,
      ], before);
      final engine = TasksEngine(db, clock: () => DateTime(2027, 2, 7, 9));
      final tasks = await engine.tasks();
      expect(tasks, hasLength(3));
      expect(
        tasks.every(
          (task) =>
              task.shopKey == null &&
              !task.amountVaries &&
              task.paidPaise == null,
        ),
        isTrue,
      );
      expect(await engine.refusedExpenses(), isEmpty);
      expect((await engine.skip('t-2')).next, DateTime(2027, 5, 2));
      await db.close();
    },
  );

  test(
    '30 to 33 keeps every task, reminder and repeat, none a payment',
    () async {
      final schema = await verifier.schemaAt(30);
      schema.rawDatabase.execute(
        'INSERT INTO tasks (id, title, details, due_date, due_minute, remind, repeat, repeat_day, done_at, repeat_of, created_at, updated_at) VALUES '
        "('t-1', 'Call electrician', 'Fan', '2026-12-15', 1080, 'at_time', 'none', NULL, NULL, NULL, 1, 2), "
        "('t-2', 'Water the plants', '', '2026-12-16', NULL, NULL, 'daily', NULL, NULL, NULL, 1, 2), "
        "('t-3', 'Water the plants', '', '2026-12-15', NULL, NULL, 'none', NULL, 5, 't-2', 1, 2), "
        "('t-4', 'Gym', '', '2026-12-18', 420, '10_min', 'weekly', NULL, NULL, NULL, 1, 2), "
        "('t-5', 'Rent', '', '2027-02-28', 600, '1_hour', 'monthly', 31, NULL, NULL, 1, 2)",
      );
      const old =
          'SELECT id, title, details, due_date, due_minute, remind, repeat, repeat_day, done_at, repeat_of, created_at, updated_at '
          'FROM tasks ORDER BY id';
      final before = [
        for (final row in schema.rawDatabase.select(old))
          Map<String, Object?>.of(row),
      ];
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 33);
      final after = await db.customSelect(old).get();
      expect([for (final row in after) row.data], before);
      expect(after, hasLength(5));

      // Through the engine they are plain tasks, and tick as before.
      final engine = TasksEngine(db, clock: () => DateTime(2027, 2, 28, 9));
      final tasks = await engine.tasks();
      expect(tasks.any((task) => task.isPayment), isFalse);
      expect(tasks.every((task) => task.expenseId == null), isTrue);
      expect((await engine.tick('t-5')).next, DateTime(2027, 3, 31));

      // The new repeats and an amount fit now.
      await engine.add(
        TaskInput(
          title: 'Skytel recharge',
          due: DateTime(2027, 3, 1),
          repeat: TaskRepeat.days,
          every: 84,
          amountPaise: 85900,
        ),
      );
      await db.close();
    },
  );

  test('32 to 33 keeps every task, match and refusal', () async {
    final schema = await verifier.schemaAt(32);
    schema.rawDatabase.execute(
      'INSERT INTO tasks (id, title, details, due_date, repeat, repeat_every, done_at, amount_paise, category_id, expense_id, repeat_of, shop_key, amount_varies, paid_paise, created_at, updated_at) VALUES '
      "('t-1', 'Call electrician', 'Fan', '2026-12-15', 'none', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, 1, 2), "
      "('t-2', 'Green Gas', '', '2027-01-10', 'monthly', NULL, NULL, 24000, 'category-bills', NULL, NULL, 'green gas', 1, NULL, 1, 2), "
      "('t-3', 'Green Gas', '', '2026-12-10', 'none', NULL, 5, 21000, 'category-bills', 'e-1', 't-2', NULL, 0, 24000, 1, 2)",
    );
    schema.rawDatabase.execute(
      "INSERT INTO payment_refusals VALUES ('e-9', 7)",
    );
    const old =
        'SELECT id, title, details, due_date, repeat, repeat_every, done_at, amount_paise, category_id, expense_id, repeat_of, shop_key, amount_varies, paid_paise, created_at, updated_at '
        'FROM tasks ORDER BY id';
    final before = [
      for (final row in schema.rawDatabase.select(old))
        Map<String, Object?>.of(row),
    ];
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 33);
    expect([
      for (final row in await db.customSelect(old).get()) row.data,
    ], before);
    final engine = TasksEngine(db, clock: () => DateTime(2027, 1, 10, 9));
    expect(
      (await engine.tasks()).every(
        (task) => task.earlier.isEmpty && task.bank == null,
      ),
      isTrue,
    );
    expect(await engine.refusedExpenses(), {'e-9'});
    expect((await engine.repeatAnswers()).never, isEmpty);
    await db.close();
  });

  test('19 to 20 keeps every account and card, with no alert email', () async {
    final schema = await verifier.schemaAt(19);
    schema.rawDatabase.execute(
      'INSERT INTO accounts (id, kind, name, bank_name, bank_code, last4, is_default, created_at) '
      "VALUES ('bank-1', 'bank', 'Primary', 'Federal Bank', 'FEDBNK', '2210', 1, 0), "
      "('card-1', 'credit_card', 'Kiwi', 'YES BANK', 'YESBNK', '4417', 0, 0)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 20);
    final rows = await db
        .customSelect('SELECT id, last4, alert_email FROM accounts ORDER BY id')
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {'id': 'bank-1', 'last4': '2210', 'alert_email': null},
        {'id': 'card-1', 'last4': '4417', 'alert_email': null},
      ],
    );
    await db.close();
  });

  test(
    '26 to 27 keeps every card and its billing date, with no due date',
    () async {
      final schema = await verifier.schemaAt(26);
      schema.rawDatabase.execute(
        'INSERT INTO accounts (id, kind, name, bank_name, bank_code, last4, bill_due_day, is_default, created_at) '
        "VALUES ('card-1', 'credit_card', 'Kiwi', 'YES BANK', 'YESBNK', '4417', 18, 0, 0)",
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 27);
      final rows = await db
          .customSelect('SELECT id, bill_due_day, bill_pay_days FROM accounts')
          .get();
      expect(
        [for (final row in rows) row.data],
        [
          {'id': 'card-1', 'bill_due_day': 18, 'bill_pay_days': null},
        ],
      );
      await expectLater(
        db.customStatement(
          "UPDATE accounts SET bill_pay_days = 28 WHERE id = 'card-1'",
        ),
        throwsA(anything),
      );
      await db.close();
    },
  );

  test('21 to 22 keeps every payment and its sources, and allows card bill adjustments', () async {
    final schema = await verifier.schemaAt(21);
    schema.rawDatabase.execute(
      'INSERT INTO capture_drafts (id, identity, source, sender_code, body, received_at, occurred_at, kind, '
      'amount_paise, to_person, status, transaction_id, created_at, updated_at) '
      "VALUES ('d-1', 'id-1', 'email', 'YESBNK', 'made-up text', 10, 10, 'spend', 24900, 0, 'pending', 't-1', 10, 10), "
      "('d-2', 'id-2', 'sms', NULL, NULL, 20, 20, 'spend', 8000, 0, 'confirmed', 't-2', 20, 20)",
    );
    schema.rawDatabase.execute(
      "INSERT INTO transaction_sources (draft_id, transaction_id, role, created_at) VALUES ('d-2', 't-2', 'primary', 20)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 22);
    final rows = await db
        .customSelect(
          'SELECT id, source, amount_paise, status FROM capture_drafts ORDER BY id',
        )
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {
          'id': 'd-1',
          'source': 'email',
          'amount_paise': 24900,
          'status': 'pending',
        },
        {
          'id': 'd-2',
          'source': 'sms',
          'amount_paise': 8000,
          'status': 'confirmed',
        },
      ],
    );
    final sources = await db
        .customSelect('SELECT draft_id FROM transaction_sources')
        .get();
    expect([for (final row in sources) row.data['draft_id']], ['d-2']);
    await db.customStatement(
      'INSERT INTO capture_drafts (id, identity, source, received_at, occurred_at, kind, amount_paise, to_person, '
      "status, transaction_id, created_at, updated_at) VALUES ('d-3', 'id-3', 'bill', 30, 30, 'spend', 100, 0, "
      "'pending', 't-3', 30, 30)",
    );
    await expectLater(
      db.customStatement(
        'INSERT INTO capture_drafts (id, identity, source, received_at, occurred_at, kind, amount_paise, to_person, '
        "status, transaction_id, created_at, updated_at) VALUES ('d-4', 'id-4', 'fax', 40, 40, 'spend', 100, 0, "
        "'pending', 't-4', 40, 40)",
      ),
      throwsA(anything),
    );
    await db.close();
  });

  test('20 to 21 keeps every waiting payment and its sources, and allows bank emails', () async {
    final schema = await verifier.schemaAt(20);
    schema.rawDatabase.execute(
      'INSERT INTO capture_drafts (id, identity, source, sender_code, body, received_at, occurred_at, kind, '
      'amount_paise, to_person, status, transaction_id, created_at, updated_at) '
      "VALUES ('d-1', 'id-1', 'sms', 'YESBNK', 'made-up text', 10, 10, 'spend', 24900, 0, 'pending', 't-1', 10, 10), "
      "('d-2', 'id-2', 'paste', NULL, NULL, 20, 20, 'spend', 8000, 0, 'linked', 't-2', 20, 20)",
    );
    schema.rawDatabase.execute(
      "INSERT INTO transaction_sources (draft_id, transaction_id, role, created_at) VALUES ('d-2', 't-2', 'evidence', 20)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 21);
    final rows = await db
        .customSelect(
          'SELECT id, source, amount_paise, status FROM capture_drafts ORDER BY id',
        )
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {
          'id': 'd-1',
          'source': 'sms',
          'amount_paise': 24900,
          'status': 'pending',
        },
        {
          'id': 'd-2',
          'source': 'paste',
          'amount_paise': 8000,
          'status': 'linked',
        },
      ],
    );
    final sources = await db
        .customSelect('SELECT draft_id FROM transaction_sources')
        .get();
    expect([for (final row in sources) row.data['draft_id']], ['d-2']);
    await db.customStatement(
      'INSERT INTO capture_drafts (id, identity, source, received_at, occurred_at, kind, amount_paise, to_person, '
      "status, transaction_id, created_at, updated_at) VALUES ('d-3', 'id-3', 'email', 30, 30, 'spend', 100, 0, "
      "'pending', 't-3', 30, 30)",
    );
    await expectLater(
      db.customStatement(
        'INSERT INTO capture_drafts (id, identity, source, received_at, occurred_at, kind, amount_paise, to_person, '
        "status, transaction_id, created_at, updated_at) VALUES ('d-4', 'id-4', 'fax', 40, 40, 'spend', 100, 0, "
        "'pending', 't-4', 40, 40)",
      ),
      throwsA(anything),
    );
    await db.close();
  });

  test('35 to 36 keeps every account and payment as the owner’s own', () async {
    final schema = await verifier.schemaAt(35);
    schema.rawDatabase.execute(
      'INSERT INTO accounts (id, kind, name, is_default, created_at) '
      "VALUES ('card', 'credit_card', 'Kiwi', 1, 10), ('food', 'category', 'Food', 0, 10)",
    );
    schema.rawDatabase.execute(
      'INSERT INTO ledger_transactions (id, kind, payment_method, occurred_at, local_date, revision, created_at, '
      "updated_at) VALUES ('t-1', 'expense', 'credit_card', 10, '2026-12-20', 1, 10, 10)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 36);
    final account = await db
        .customSelect("SELECT name, for_family FROM accounts WHERE id = 'card'")
        .getSingle();
    expect(account.data, {'name': 'Kiwi', 'for_family': 0});
    final payment = await db
        .customSelect('SELECT id, not_mine FROM ledger_transactions')
        .getSingle();
    expect(payment.data, {'id': 't-1', 'not_mine': 0});
    await db.close();
  });

  test('36 to 37 finds refunds and split shares by index', () async {
    final schema = await verifier.schemaAt(36);
    schema.rawDatabase.execute(
      'INSERT INTO ledger_transactions (id, kind, payment_method, occurred_at, local_date, revision, created_at, '
      "updated_at) VALUES ('t-1', 'expense', 'credit_card', 10, '2026-12-20', 1, 10, 10)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 37);
    expect(
      await db.customSelect('SELECT id FROM ledger_transactions').get(),
      hasLength(1),
    );
    // Without them, every spending total reads all payments again for each
    // payment: 10,000 of them took 24 seconds for Spending trends.
    for (final column in ['refund_of', 'split_of']) {
      final plan = await db
          .customSelect(
            "EXPLAIN QUERY PLAN SELECT id FROM ledger_transactions WHERE $column = 't-1'",
          )
          .get();
      expect(
        plan.single.data['detail'],
        contains('INDEX ledger_transactions_$column'),
      );
    }
    await db.close();
  });

  test(
    '37 to 38 keeps every account, and takes UPI IDs and sure self transfers',
    () async {
      final schema = await verifier.schemaAt(37);
      schema.rawDatabase.execute(
        'INSERT INTO accounts (id, kind, name, is_default, created_at) '
        "VALUES ('bank', 'bank', 'Primary', 1, 10)",
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 38);
      await db.customStatement(
        'INSERT INTO own_upi_ids (upi_id, account_id, shown_at, created_at) '
        "VALUES ('asha@okexample', 'bank', 20, 20)",
      );
      final row = await db
          .customSelect(
            'SELECT a.name, u.upi_id FROM own_upi_ids u JOIN accounts a ON a.id = u.account_id',
          )
          .getSingle();
      expect(row.data, {'name': 'Primary', 'upi_id': 'asha@okexample'});
      await db.customSelect('SELECT own_transfer_to FROM capture_drafts').get();
      await db.close();
    },
  );

  test(
    '38 to 39 keeps every note with its rows, and takes the new colours',
    () async {
      final schema = await verifier.schemaAt(38);
      schema.rawDatabase
        ..execute(
          'INSERT INTO notes (id, title, kind, body, colour, pinned, created_at, updated_at) '
          "VALUES ('n-1', 'Packing', 'checklist', '', 'lemon', 1, 10, 20)",
        )
        ..execute(
          'INSERT INTO note_items (note_id, position, item_text, done) '
          "VALUES ('n-1', 0, 'Towel', 0), ('n-1', 1, 'Charger', 1)",
        );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 39);
      // The table is rebuilt, and its rows would go with it by the cascade.
      expect(await db.select(db.noteItems).get(), hasLength(2));
      final note = await db.select(db.notes).getSingle();
      expect(
        (note.title, note.colour, note.pinned),
        ('Packing', 'lemon', true),
      );
      for (final colour in [
        'lemon',
        'aqua',
        'lime',
        'coral',
        'plum',
        'indigo',
        'slate',
      ]) {
        await db.customStatement('UPDATE notes SET colour = ?', [colour]);
      }
      await db.close();
    },
  );

  test('39 to 40 keeps every note and its colour, and takes any colour', () async {
    final schema = await verifier.schemaAt(39);
    for (final (i, colour) in [
      'sand',
      'aqua',
      'lime',
      'coral',
      'plum',
      'indigo',
      'slate',
    ].indexed) {
      schema.rawDatabase
        ..execute(
          'INSERT INTO notes (id, title, kind, body, colour, pinned, created_at, updated_at) '
          "VALUES ('n-$i', 'Packing', 'checklist', '', '$colour', 1, 10, 20)",
        )
        ..execute(
          "INSERT INTO note_items (note_id, position, item_text, done) VALUES ('n-$i', 0, 'Towel', 1)",
        );
    }
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 40);
    expect(await db.select(db.noteItems).get(), hasLength(7));
    final notes = await (db.select(
      db.notes,
    )..orderBy([(note) => OrderingTerm.asc(note.id)])).get();
    expect(
      [for (final note in notes) note.colour],
      [
        'sand',
        '#22D3EE',
        '#A3E635',
        '#FB8B72',
        '#D946EF',
        '#6366F1',
        '#94A3B8',
      ],
    );
    expect(NoteColour.fromDb('#22D3EE').rgb, 0x22D3EE);
    await db.customStatement('UPDATE notes SET colour = ?', [
      NoteColour.custom(0xFF00807F).db,
    ]);
    for (final wrong in ['aqua', '#22d3ee', '#22D3E', '#22D3EE0', 'red']) {
      await expectLater(
        db.customStatement('UPDATE notes SET colour = ?', [wrong]),
        throwsA(anything),
      );
    }
    await db.close();
  });

  test(
    "40 to 41 keeps the bank's debits, which were all ICICI Bank's cards",
    () async {
      final schema = await verifier.schemaAt(40);
      schema.rawDatabase.execute(
        'INSERT INTO bank_debits (id, name, shop_key, amount_paise, due_date, reference, task_id, told_at) '
        "VALUES ('b-1', 'Lake Play', 'lake play', 64000, '2026-11-18', 'AbCdEf1234', NULL, 10)",
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 41);
      final debit = await db.select(db.bankDebits).getSingle();
      expect(
        (debit.name, debit.amountPaise, debit.cardCode, debit.cardLast4),
        ('Lake Play', 64000, 'ICICIT', null),
      );
      await db.close();
    },
  );
}
