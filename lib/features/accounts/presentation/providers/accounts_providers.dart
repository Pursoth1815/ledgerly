import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/card_bills/card_bills.dart';
import '../../../../core/ledger/ledger_engine.dart';
import '../../../../core/ledger/ledger_types.dart';

part 'accounts_providers.g.dart';

// Live reads for Accounts and cards. Each one follows a watched query in the
// ledger engine, so a screen redraws by itself after any change; nothing here
// writes.

/// The bank accounts ([AccountKind.bank]) or cards ([AccountKind.creditCard])
/// that are not removed, oldest first.
@riverpod
Stream<List<LedgerAccount>> accountsOfKind(Ref ref, AccountKind kind) =>
    ref.watch(ledgerEngineProvider).watchAccounts(kind);

/// The spending from [from] up to [to], for the wallet's totals: this
/// calendar month, and each card's bill running now.
@riverpod
Stream<SpendingReport> walletSpending(Ref ref, DateTime from, DateTime to) =>
    ref.watch(ledgerEngineProvider).watchSpending(from, to);

/// Each card's bill running on [day], by card, for the wallet's amounts.
@riverpod
Stream<Map<String, CardBill>> runningBills(Ref ref, DateTime day) => ref.watch(cardBillsProvider).watchRunning(day);
