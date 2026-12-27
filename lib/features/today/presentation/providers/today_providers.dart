import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/backup/backup_engine.dart';
import '../../../../core/card_bills/card_bills.dart';
import '../../../../core/ledger/ledger_engine.dart';
import '../../../../core/ledger/ledger_types.dart';
import '../../../../core/planner/paid_expenses.dart';
import '../../../../core/planner/planner_types.dart';
import '../../../../core/travel/travel_engine.dart';
import '../../../../core/travel/travel_types.dart';

part 'today_providers.g.dart';

// Live reads for Today's cards. Each follows a watched query in an engine,
// so Today redraws by itself after any change; nothing here writes.

/// Spending in [month]'s calendar month so far, for the Spending card. Today's
/// own total is the part of it dated today.
@riverpod
Stream<SpendingReport> todayMonthSpending(Ref ref, DateTime month) => ref
    .watch(ledgerEngineProvider)
    .watchSpending(DateTime(month.year, month.month), DateTime(month.year, month.month + 1));

/// Every trip, so Today knows whether Trips this week has anything to show.
@riverpod
Stream<List<Trip>> todayTrips(Ref ref) => ref.watch(travelEngineProvider).watchTrips();

/// Every task, so Today knows whether the Tasks card has anything to show.
@riverpod
Stream<List<Task>> todayTasks(Ref ref) => ref.watch(paidExpensesProvider).watchAgenda();

/// Where backup stands, for the Backup card.
@riverpod
Stream<BackupStatus> todayBackupStatus(Ref ref) => ref.watch(backupEngineProvider).watchStatus();

/// The card bills to show on [day] (B1 to B4), as payments and expenses
/// change. A new day reads them again.
@riverpod
Stream<List<TodayBill>> todayBills(Ref ref, DateTime day) => ref.watch(cardBillsProvider).watchTodayBills();
