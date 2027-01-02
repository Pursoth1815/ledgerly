import 'package:drift/drift.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_database.steps.dart';
import 'migrations/unique_category_looks.dart';
import 'tables/background.dart';
import 'tables/backup.dart';
import 'tables/capture.dart';
import 'tables/ledger.dart';
import 'tables/planner.dart';
import 'tables/settings.dart';
import 'tables/shows.dart';
import 'tables/travel.dart';
import 'tables/vault.dart';
import 'tables/wellbeing.dart';

part 'app_database.g.dart';

final _log = Logger('core.database');

/// The app's single database (ADR 0004).
///
/// One file, one schema version for the whole app. Each owner (an engine or a
/// feature) adds its tables in the phase that builds it, grouped in
/// `core/database/tables/`, and reads and writes them only through its own
/// DAO. Migrations are generated and tested with `drift_dev make-migrations`
/// (ADR 0005); never edit a released step.
@DriftDatabase(
  tables: [
    JobCheckpoints,
    AppSettings,
    Accounts,
    OwnUpiIds,
    Categories,
    LedgerTransactions,
    People,
    Loans,
    Postings,
    TransactionRevisions,
    BalanceCheckpoints,
    BackupConfigs,
    BackupRuns,
    CaptureDrafts,
    TransactionSources,
    MerchantMemory,
    SplitPairs,
    IgnoredPatterns,
    Trips,
    TicketDrafts,
    Shows,
    Notes,
    NoteItems,
    Tasks,
    PaymentRefusals,
    BankDebits,
    RepeatAnswers,
    VaultCategories,
    VaultDocuments,
    UsageDays,
    UsageAppDays,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The engines save in transactions, so this one place logs each save that
  /// failed or was refused. The screen that asked still tells the owner.
  @override
  Future<T> transaction<T>(Future<T> Function() action, {bool requireNew = false}) async {
    try {
      return await super.transaction(action, requireNew: requireNew);
    } on Object catch (error, stack) {
      _log.warning('save_failed', error, stack);
      rethrow;
    }
  }

  @override
  int get schemaVersion => 41;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: stepByStep(
      // Phase 0B: background job checkpoints (ADR 0013).
      from1To2: (migrator, schema) async {
        await migrator.createTable(schema.jobCheckpoints);
      },
      // Phase 1: app settings, starting with the theme.
      from2To3: (migrator, schema) async {
        await migrator.createTable(schema.appSettings);
      },
      // Phase 2: the double-entry ledger (ADR 0006).
      from3To4: (migrator, schema) async {
        await migrator.createTable(schema.accounts);
        await migrator.createTable(schema.categories);
        await migrator.createTable(schema.ledgerTransactions);
        await migrator.createTable(schema.postings);
        await migrator.createTable(schema.transactionRevisions);
        await migrator.createTable(schema.balanceCheckpoints);
      },
      // Phase 2, part 2: the bank name of each account and card.
      from4To5: (migrator, schema) async {
        await migrator.addColumn(schema.accounts, schema.accounts.bankName);
      },
      // Phase 2, part 4: sixteen colours, and no two categories share a
      // colour or an icon. Tidy the rows first, then rebuild the table with
      // the new limits.
      from5To6: (migrator, schema) async {
        final rows = await customSelect('SELECT account_id, colour, icon FROM categories ORDER BY sort_order').get();
        final looks = uniqueCategoryLooks([
          for (final row in rows) (row.read<String>('account_id'), row.read<int>('colour'), row.read<String>('icon')),
        ]);
        // The old table still checks colours 0 to 7 and has no unique keys,
        // so its check is paused for the new colours; the rebuilt table
        // checks them all again as the rows are copied in.
        await customStatement('PRAGMA ignore_check_constraints = ON');
        try {
          for (final (id, colour, icon) in looks) {
            await customUpdate(
              'UPDATE categories SET colour = ?, icon = ? WHERE account_id = ?',
              variables: [Variable.withInt(colour), Variable.withString(icon), Variable.withString(id)],
            );
          }
        } finally {
          await customStatement('PRAGMA ignore_check_constraints = OFF');
        }
        await migrator.alterTable(TableMigration(schema.categories));
      },
      // Phase 2, part 4, review: twenty-five colours, as many as the icons.
      // Misc, the new default, is added by the ledger's defaults on start.
      from6To7: (migrator, schema) async {
        await migrator.alterTable(TableMigration(schema.categories));
      },
      // Phase 2, part 6: backup settings and runs (ADR 0011).
      from7To8: (migrator, schema) async {
        await migrator.createTable(schema.backupConfigs);
        await migrator.createTable(schema.backupRuns);
      },
      // Phase 2, part 8b: the day each credit card's bill is due.
      from8To9: (migrator, schema) async {
        await migrator.addColumn(schema.accounts, schema.accounts.billDueDay);
      },
      // Phase 3: the capture inbox (ADR 0007).
      from9To10: (migrator, schema) async {
        await migrator.createTable(schema.captureDrafts);
        await migrator.createTable(schema.transactionSources);
        await migrator.createIndex(schema.transactionSourcesOneRole);
        await migrator.createTable(schema.merchantMemory);
      },
      // Phase 3, round 12: Not a pair, and messages to ignore.
      from10To11: (migrator, schema) async {
        await migrator.createTable(schema.splitPairs);
        await migrator.createTable(schema.ignoredPatterns);
      },
      // Phase 3, round 12 fix: money that arrived is half of one pair only.
      from11To12: (migrator, schema) async {
        await migrator.addColumn(schema.captureDrafts, schema.captureDrafts.settledWith);
      },
      // Phase 3, round 12: "I lent it", kept in the inbox until Phase 4.
      from12To13: (migrator, schema) async {
        await migrator.addColumn(schema.captureDrafts, schema.captureDrafts.lentAt);
      },
      // Phase 4: who was lent money, and each loan (proposal section 6).
      from13To14: (migrator, schema) async {
        await migrator.createTable(schema.people);
        await migrator.createTable(schema.loans);
      },
      // Phase 5: train and bus trips (proposal section 7).
      from14To15: (migrator, schema) async {
        await migrator.createTable(schema.trips);
      },
      // Phase 5: a ticket's arrival time (mockup 6b).
      from15To16: (migrator, schema) async {
        await migrator.addColumn(schema.trips, schema.trips.arriveMinute);
      },
      from16To17: (migrator, schema) async {
        await migrator.addColumn(schema.trips, schema.trips.fileId);
        await migrator.addColumn(schema.trips, schema.trips.fileKind);
        await migrator.addColumn(schema.trips, schema.trips.filePages);
        await migrator.addColumn(schema.trips, schema.trips.cryptoFormat);
      },
      from17To18: (migrator, schema) async {
        // A train's seat column held its berth until Seat no. came apart.
        await migrator.addColumn(schema.trips, schema.trips.berth);
        await customStatement("UPDATE trips SET berth = seat, seat = NULL WHERE kind = 'train'");
      },
      // Phase 5: tickets read from SMS, and what they add to a ticket.
      from18To19: (migrator, schema) async {
        await migrator.createTable(schema.ticketDrafts);
        await migrator.addColumn(schema.trips, schema.trips.chartPrepared);
        await migrator.addColumn(schema.trips, schema.trips.boardingFrom);
        await migrator.addColumn(schema.trips, schema.trips.vehicle);
        await migrator.addColumn(schema.trips, schema.trips.conductorPhone);
        await migrator.addColumn(schema.trips, schema.trips.platform);
      },
      // Phase 6: the alert email of each bank account and card.
      from19To20: (migrator, schema) async {
        await migrator.addColumn(schema.accounts, schema.accounts.alertEmail);
      },
      // Phase 6, part 2: a payment can come from a bank email. The table is
      // rebuilt with the new check; the rows are copied as they are.
      from20To21: (migrator, schema) async {
        await migrator.alterTable(TableMigration(schema.captureDrafts));
      },
      // Phase 6, part 5: a card bill paid more waits as an adjustment, which
      // Loopd made itself. The table is rebuilt with the new check.
      from21To22: (migrator, schema) async {
        await migrator.alterTable(TableMigration(schema.captureDrafts));
      },
      // Phase 7, part 1: notes (proposal section 8).
      from22To23: (migrator, schema) async {
        await migrator.createTable(schema.notes);
        await migrator.createTable(schema.noteItems);
      },
      // Phase 7, part 2: tasks (proposal section 8).
      from23To24: (migrator, schema) async {
        await migrator.createTable(schema.tasks);
      },
      // Phase 8, part 1: the Document Vault (proposal section 8). The default
      // categories are added when Loopd starts (VaultEngine.ensureDefaults).
      from24To25: (migrator, schema) async {
        await migrator.createTable(schema.vaultCategories);
        await migrator.createTable(schema.vaultDocuments);
      },
      // Phase 9, part 2: Screen time's daily summaries (proposal section 9).
      from25To26: (migrator, schema) async {
        await migrator.createTable(schema.usageDays);
        await migrator.createTable(schema.usageAppDays);
      },
      // A credit card's due date, as days after its billing date (owner,
      // 13 Dec 2026).
      from26To27: (migrator, schema) async {
        await migrator.addColumn(schema.accounts, schema.accounts.billPayDays);
      },
      // Phase 11, part 1: a train's berth is LB, MB, UB, SL or SU and its
      // seat is the number (owner, 19 Dec 2026). The SMS gives only the
      // number, which was kept as the berth: it moves to the seat. A waiting
      // ticket gets a seat of its own; a bus's seat waited as its berth.
      from27To28: (migrator, schema) async {
        await migrator.addColumn(schema.ticketDrafts, schema.ticketDrafts.seat);
        await customStatement('UPDATE ticket_drafts SET seat = berth, berth = NULL WHERE berth IS NOT NULL');
        await customStatement(
          "UPDATE trips SET seat = berth, berth = NULL WHERE kind = 'train' AND seat IS NULL "
          "AND berth GLOB '[0-9]*' AND berth NOT GLOB '*[^0-9]*'",
        );
      },
      // Phase 11, part 3: money the owner borrowed and pays back. Both tables
      // are rebuilt with the new checks; the rows are copied as they are.
      // Foreign keys are switched on only after the upgrade (beforeOpen).
      from28To29: (migrator, schema) async {
        await migrator.alterTable(TableMigration(schema.accounts));
        await migrator.alterTable(TableMigration(schema.ledgerTransactions));
      },
      // Phase 11, part 4: a friend's share of a split bill is a loan linked
      // to the expense for the owner's share.
      from29To30: (migrator, schema) async {
        await migrator.addColumn(schema.ledgerTransactions, schema.ledgerTransactions.splitOf);
      },
      // Phase 12, part 1: tasks with an amount are payments, and more ways to
      // repeat. The table is rebuilt with the new check; the rows are copied
      // as they are.
      from30To31: (migrator, schema) async {
        final tasks = schema.tasks;
        await migrator.alterTable(
          TableMigration(tasks, newColumns: [tasks.repeatEvery, tasks.amountPaise, tasks.categoryId, tasks.expenseId]),
        );
      },
      // Phase 12, part 1, PR B: what a payment learnt from a "Yes", and the
      // expenses that are not one.
      from31To32: (migrator, schema) async {
        final tasks = schema.tasks;
        await migrator.addColumn(tasks, tasks.shopKey);
        await migrator.addColumn(tasks, tasks.amountVaries);
        await migrator.addColumn(tasks, tasks.paidPaise);
        await migrator.createTable(schema.paymentRefusals);
      },
      // Phase 12, part 1, PR C: debits the bank tells of, the answers to
      // "Repeat?", and the amounts paid before a payment was added.
      from32To33: (migrator, schema) async {
        await migrator.addColumn(schema.tasks, schema.tasks.earlierPaise);
        await migrator.createTable(schema.bankDebits);
        await migrator.createTable(schema.repeatAnswers);
      },
      // Phase 12, part 3: show tickets (ADR 0023).
      from33To34: (migrator, schema) async {
        await migrator.createTable(schema.shows);
      },
      // The booking's own page on BookMyShow, for Open app.
      from34To35: (migrator, schema) async {
        await migrator.addColumn(schema.shows, schema.shows.ticketUrl);
      },
      // Not my spending, and accounts used for family.
      from35To36: (migrator, schema) async {
        await migrator.addColumn(schema.accounts, schema.accounts.forFamily);
        await migrator.addColumn(schema.ledgerTransactions, schema.ledgerTransactions.notMine);
      },
      // Phase 14, part 5: refunds and split shares are found by index.
      from36To37: (migrator, schema) async {
        await migrator.createIndex(schema.ledgerTransactionsRefundOf);
        await migrator.createIndex(schema.ledgerTransactionsSplitOf);
      },
      // The owner's own UPI IDs, for their QR, and the self transfers that
      // are not asked about.
      from37To38: (migrator, schema) async {
        await migrator.createTable(schema.ownUpiIds);
        await migrator.addColumn(schema.captureDrafts, schema.captureDrafts.ownTransferTo);
      },
      // Six more colours for notes. The table is rebuilt with the new check;
      // the rows are copied as they are.
      from38To39: (migrator, schema) async {
        await migrator.alterTable(TableMigration(schema.notes));
      },
      // Any colour for a note, and only six by name (owner, 1 Jan 2027). A
      // note in one of the other six keeps its colour.
      from39To40: (migrator, schema) async {
        await migrator.alterTable(
          TableMigration(
            schema.notes,
            columnTransformer: {
              schema.notes.colour: const CustomExpression<String>(
                "CASE colour WHEN 'aqua' THEN '#22D3EE' WHEN 'lime' THEN '#A3E635' WHEN 'coral' THEN '#FB8B72' "
                "WHEN 'plum' THEN '#D946EF' WHEN 'indigo' THEN '#6366F1' WHEN 'slate' THEN '#94A3B8' ELSE colour END",
              ),
            },
          ),
        );
      },
      // The card a coming debit is taken from (mockup 47). Only ICICI Bank's
      // credit card wording was ever read, so the saved ones are its cards.
      from40To41: (migrator, schema) async {
        await migrator.addColumn(schema.bankDebits, schema.bankDebits.cardCode);
        await migrator.addColumn(schema.bankDebits, schema.bankDebits.cardLast4);
        await customStatement("UPDATE bank_debits SET card_code = 'ICICIT'");
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// The open database. Opened in `bootstrap()` before the first frame and
/// injected by overriding this provider.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) => throw UnimplementedError('appDatabaseProvider is overridden in bootstrap');
