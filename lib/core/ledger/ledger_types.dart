/// The kinds and methods of the double-entry ledger (ADR 0006). Each value
/// keeps the exact text stored in the database.
library;

import 'dart:math' as math;

import 'ledger_defaults.dart';

enum AccountKind {
  bank('bank'),
  creditCard('credit_card'),
  cash('cash'),
  category('category'),
  income('income'),
  loan('loan'),

  /// Money the owner borrowed from a person and owes them (Phase 11, part
  /// 3). Like a loan, each is its own account, linked to its person.
  debt('debt'),
  adjustment('adjustment'),
  writeOff('write_off'),
  opening('opening');

  const AccountKind(this.db);

  final String db;

  static AccountKind fromDb(String value) => values.firstWhere((kind) => kind.db == value);

  /// Where money can actually be held or owed: a bank account, a card or
  /// Cash in hand.
  bool get holdsMoney => this == bank || this == creditCard || this == cash;
}

enum TransactionKind {
  expense('expense'),
  refund('refund'),
  income('income'),
  transfer('transfer'),
  cardPayment('card_payment'),
  loan('loan'),
  repayment('repayment'),
  writeOff('write_off'),

  /// Money borrowed from a person, and money paid back to them (Phase 11,
  /// part 3). Neither is income or spending.
  borrow('borrow'),
  payBack('pay_back'),
  adjustment('adjustment'),
  openingBalance('opening_balance');

  const TransactionKind(this.db);

  final String db;

  static TransactionKind fromDb(String value) => values.firstWhere((kind) => kind.db == value);
}

enum PaymentMethod {
  upi('upi'),
  creditCard('credit_card'),
  cash('cash'),

  /// The next three come only from bank SMS (Phase 3); the form never offers
  /// them.
  debitCard('debit_card'),
  netBanking('net_banking'),
  autoDebit('auto_debit');

  const PaymentMethod(this.db);

  final String db;

  static PaymentMethod fromDb(String value) => values.firstWhere((method) => method.db == value);

  /// The kind of account the money comes from (or returns to, for a refund).
  AccountKind get fundingKind => switch (this) {
    creditCard => AccountKind.creditCard,
    cash => AccountKind.cash,
    _ => AccountKind.bank,
  };

  /// Loopd shows only UPI, Credit Card and Cash: the bank-only methods count
  /// as UPI in every total (owner's decision, 17 Nov 2026).
  PaymentMethod get shownAs => switch (this) {
    debitCard || netBanking || autoDebit => upi,
    _ => this,
  };
}

/// Fixed ids of the accounts every install has.
abstract final class SystemAccounts {
  static const cash = 'cash';
  static const adjustment = 'adjustment';
  static const opening = 'opening';
  static const income = 'income';
  static const writeOff = 'write_off';

  static const all = {cash, adjustment, opening, income, writeOff};
}

/// Where a balance checkpoint came from.
abstract final class CheckpointSource {
  /// A balance checked in a bank or card app and typed in. It is compared
  /// with the tracked balance, never applied.
  static const manual = 'manual';

  /// An Update count of Cash in hand. Cash has no bank to ask, so the latest
  /// count is its balance from then on.
  static const count = 'count';
}

/// A bank account or credit card as screens show it (proposal section 4).
class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.kind,
    required this.nickname,
    required this.isDefault,
    this.bankName,
    this.bankCode,
    this.last4,
    this.billDueDay,
    this.billPayDays,
    this.alertEmail,
    this.forFamily = false,
  });

  final String id;
  final AccountKind kind;
  final String nickname;
  final String? bankName;

  /// The six-letter SMS sender code; empty for a bank typed by hand.
  final String? bankCode;

  /// The last four digits; a bank account can have only its last three
  /// (owner, 1 Dec 2026).
  final String? last4;
  final bool isDefault;

  /// A credit card's billing date, the day of the month its bill is made,
  /// 1 to 31; null when not set. (Named before the due date came.)
  final int? billDueDay;

  /// How many days after the billing date the bill must be paid by, 1 to
  /// 27 (owner, 13 Dec 2026); null when not set: the bill is due on its
  /// billing date.
  final int? billPayDays;

  /// The highest [billPayDays]: the next billing date always comes after
  /// the last bill's due date.
  static const mostPayDays = 27;

  /// The day the bill made on [billingDate] must be paid by: [billPayDays]
  /// after it, or the billing date itself when not set.
  DateTime payBy(DateTime billingDate) =>
      DateTime(billingDate.year, billingDate.month, billingDate.day + (billPayDays ?? 0));

  /// The address the bank sends this account's alert emails to, in lower
  /// case; null when not set (Phase 6).
  final String? alertEmail;

  /// Used for family: its new payments start as "Not my spending" (owner,
  /// 29 Dec 2026).
  final bool forFamily;

  /// The next day this card's bill is due, today included; null when no due
  /// day is set. A month too short for the day uses its last day.
  DateTime? nextBillDue(DateTime now) {
    final day = billDueDay;
    if (day == null) return null;
    DateTime inMonth(int month) {
      final last = DateTime(now.year, month + 1, 0).day;
      return DateTime(now.year, month, day > last ? last : day);
    }

    final today = DateTime(now.year, now.month, now.day);
    final thisMonth = inMonth(now.month);
    return thisMonth.isBefore(today) ? inMonth(now.month + 1) : thisMonth;
  }

  /// The first day of the bill made on [billingDate]: the billing date a
  /// month before. Null when no billing date is set.
  DateTime? billFrom(DateTime billingDate) {
    final day = billDueDay;
    if (day == null) return null;
    final last = DateTime(billingDate.year, billingDate.month, 0).day;
    return DateTime(billingDate.year, billingDate.month - 1, day > last ? last : day);
  }

  /// The first day of the bill running now: the last billing date, today
  /// included, so with the billing date on the 18th, 18 Nov until 17 Dec. As
  /// on the bank's statement, a billing date's expenses are the next bill's
  /// (owner, 13 Dec 2026, reversing 9 Dec 2026). Null when no billing date
  /// is set.
  DateTime? billStart(DateTime now) {
    final made = billMadeAfter(now);
    return made == null ? null : billFrom(made);
  }

  /// The last day of the bill running now: the day before the next billing
  /// date after today. Null when no billing date is set.
  DateTime? billLast(DateTime now) {
    final made = billMadeAfter(now);
    return made == null ? null : DateTime(made.year, made.month, made.day - 1);
  }

  /// The billing date of the bill that what happens on [now]'s day is on:
  /// the next one after it, that day not included.
  DateTime? billMadeAfter(DateTime now) => nextBillDue(DateTime(now.year, now.month, now.day + 1));
}

/// An expense category as screens show it: its name, a colour index into
/// the category palette (0 to 7) and an icon key, such as food or bus.
class LedgerCategory {
  const LedgerCategory({
    required this.id,
    required this.name,
    required this.colour,
    required this.icon,
    this.builtIn = false,
  });

  final String id;
  final String name;
  final int colour;
  final String icon;

  /// One of the default set, which cannot be deleted; only categories the
  /// owner added can.
  final bool builtIn;
}

/// A saved refund, as the refund form loads it for editing.
class RefundRecord {
  const RefundRecord({
    required this.id,
    required this.revision,
    required this.originalId,
    required this.amountPaise,
    required this.method,
    required this.destinationAccountId,
    required this.occurredAt,
    this.note,
  });

  final String id;
  final int revision;

  /// The purchase it belongs to.
  final String originalId;
  final int amountPaise;
  final PaymentMethod method;
  final String destinationAccountId;
  final DateTime occurredAt;
  final String? note;
}

/// A saved expense, as the expense form loads it for editing.
class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.revision,
    required this.amountPaise,
    required this.method,
    required this.fundingAccountId,
    required this.categoryId,
    required this.occurredAt,
    this.channel,
    this.merchant,
    this.note,
    this.shares = const [],
    this.notMine = false,
  });

  final String id;

  /// The revision on screen; undo needs it to know nothing changed since.
  final int revision;
  final int amountPaise;

  /// As stored, which may be a bank-only method such as debit card; screens
  /// show [PaymentMethod.shownAs].
  final PaymentMethod method;
  final String fundingAccountId;
  final String categoryId;
  final DateTime occurredAt;
  final String? channel;
  final String? merchant;
  final String? note;

  /// The friends' shares when the bill was split; [amountPaise] is then the
  /// owner's share only.
  final List<SplitShare> shares;

  /// Paid for someone else, such as family: only in its card's bill.
  final bool notMine;

  /// The whole bill: the owner's share and the friends'.
  int get billPaise => amountPaise + shares.fold<int>(0, (sum, share) => sum + share.amountPaise);
}

/// A transaction as the engine checks it before writing: its postings by
/// account (+ in, − out), which always sum to zero.
class LedgerEntry {
  const LedgerEntry({
    required this.kind,
    required this.occurredAt,
    required this.postings,
    this.method,
    this.channel,
    this.merchant,
    this.note,
    this.refundOf,
    this.splitOf,
    this.notMine = false,
  });

  final TransactionKind kind;
  final PaymentMethod? method;
  final String? channel;
  final DateTime occurredAt;
  final String? merchant;
  final String? note;
  final String? refundOf;

  /// For a loan: the expense whose bill it is a friend's share of.
  final String? splitOf;

  /// For an expense: "Not my spending" (owner, 29 Dec 2026).
  final bool notMine;
  final Map<String, int> postings;

  /// The same entry with other postings, such as when a deleted category's
  /// expenses move to another.
  LedgerEntry withPostings(Map<String, int> postings) => LedgerEntry(
    kind: kind,
    occurredAt: occurredAt,
    postings: postings,
    method: method,
    channel: channel,
    merchant: merchant,
    note: note,
    refundOf: refundOf,
    splitOf: splitOf,
    notMine: notMine,
  );

  /// The same expense as the owner's spending, or not.
  LedgerEntry asNotMine() => LedgerEntry(
    kind: kind,
    occurredAt: occurredAt,
    postings: postings,
    method: method,
    channel: channel,
    merchant: merchant,
    note: note,
    notMine: true,
  );
}

/// One expense, or one refund, in a spending report (the Money tab).
class SpendingEntry {
  const SpendingEntry({
    required this.id,
    required this.isRefund,
    required this.occurredAt,
    required this.localDate,
    required this.amountPaise,
    required this.method,
    required this.accountId,
    required this.accountName,
    required this.categoryId,
    this.channel,
    this.merchant,
    this.note,
    this.refundedPaise = 0,
    this.splitPaise = 0,
    this.splitLeftPaise = 0,
    this.originalId,
    this.originalDate,
    this.savedAt,
    this.notMine = false,
  });

  final String id;

  /// A refund is listed on the day it came back, but its amount counts in
  /// its purchase's period ([SpendingReport] totals leave it out). One with
  /// no [originalId] is for a purchase Loopd does not have: it only lowers
  /// the card's bill.
  final bool isRefund;

  /// Paid for someone else, such as family, or that purchase's refund
  /// (owner, 29 Dec 2026): it counts in its card's bill
  /// ([SpendingReport.paidPaise]) and in no total.
  final bool notMine;
  final DateTime occurredAt;

  /// The local day, YYYY-MM-DD.
  final String localDate;

  /// The purchase, or the money that came back; always positive.
  final int amountPaise;

  /// As shown: the bank-only methods count as UPI.
  final PaymentMethod method;

  /// The bank account, card or Cash in hand it was paid from, or that a
  /// refund came back to, and its name (kept for removed accounts).
  final String accountId;
  final String accountName;
  final String categoryId;
  final String? channel;
  final String? merchant;
  final String? note;

  /// For a purchase: its live refunds so far, whenever they came.
  final int refundedPaise;

  /// For a split bill (Phase 11, part 4): the friends' shares, which went
  /// to Dues; [amountPaise] is then the owner's share, and only that is the
  /// owner's spending, whatever the friends pay back (owner, 31 Dec 2026,
  /// replacing 20 Dec 2026). The card's bill counts [billPaise]. What the
  /// friends still owe is [splitLeftPaise].
  final int splitPaise;
  final int splitLeftPaise;

  /// The whole bill of a split purchase; the purchase alone otherwise.
  int get billPaise => amountPaise + splitPaise;

  /// The same entry with what its friends still owe, as Dues has it now.
  SpendingEntry withSplitLeft(int leftPaise) => SpendingEntry(
    id: id,
    isRefund: isRefund,
    occurredAt: occurredAt,
    localDate: localDate,
    amountPaise: amountPaise,
    method: method,
    accountId: accountId,
    accountName: accountName,
    categoryId: categoryId,
    channel: channel,
    merchant: merchant,
    note: note,
    refundedPaise: refundedPaise,
    splitPaise: splitPaise,
    splitLeftPaise: leftPaise,
    originalId: originalId,
    originalDate: originalDate,
    savedAt: savedAt,
    notMine: notMine,
  );

  /// The part of a refund a card's bill takes, when two bills share it.
  SpendingEntry refundPart(int paise) => SpendingEntry(
    id: id,
    isRefund: isRefund,
    occurredAt: occurredAt,
    localDate: localDate,
    amountPaise: paise,
    method: method,
    accountId: accountId,
    accountName: accountName,
    categoryId: categoryId,
    channel: channel,
    merchant: merchant,
    note: note,
    originalId: originalId,
    originalDate: originalDate,
    savedAt: savedAt,
    notMine: notMine,
  );

  /// For a refund: the purchase it belongs to, and that purchase's local day.
  final String? originalId;
  final String? originalDate;

  /// When it was first saved, not when it was paid.
  final DateTime? savedAt;

  /// What a purchase counts for in totals after its refunds, the owner's
  /// share of a split bill; 0 for a refund
  /// and for what is not the owner's spending.
  int get countedPaise => isRefund || notMine ? 0 : amountPaise - refundedPaise;

  /// The shop a purchase was paid to (Phase 11, part 5); null for a refund
  /// or a purchase with no Paid to.
  String? get shopKey => isRefund ? null : shopKeyOf(merchant);

  /// A shop is its Paid to name, capitals and spaces ignored, and never
  /// joined with another name (owner, 20 Dec 2026). The category memory
  /// matches payees the same way.
  static String? shopKeyOf(String? name) {
    final key = name?.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return key == null || key.isEmpty ? null : key;
  }
}

/// One shop's spending in a [SpendingReport]: its latest name and category,
/// how many purchases, and what they count for.
class ShopSpending {
  const ShopSpending({
    required this.key,
    required this.name,
    required this.categoryId,
    required this.count,
    required this.paise,
  });

  final String key;
  final String name;
  final String categoryId;
  final int count;
  final int paise;
}

/// Spending over a period: purchases dated in it, net of their refunds
/// (refunds always count in the purchase's period, owner, 18 Nov 2026),
/// plus the refunds that came back in it, for the list.
class SpendingReport {
  const SpendingReport(this.entries);

  /// Newest first.
  final List<SpendingEntry> entries;

  /// The same report for one bank account, card or Cash in hand.
  SpendingReport only(String accountId) => SpendingReport([
    for (final e in entries)
      if (e.accountId == accountId) e,
  ]);

  /// [entries] for a list: a refund whose purchase is here is left out, as
  /// that purchase's row says what came back (owner, 31 Dec 2026).
  List<SpendingEntry> get listed {
    final bought = {
      for (final e in entries)
        if (!e.isRefund) e.id,
    };
    return [
      for (final e in entries)
        if (!e.isRefund || !bought.contains(e.originalId)) e,
    ];
  }

  int get totalPaise => entries.fold(0, (sum, e) => sum + e.countedPaise);

  /// As a card's bill counts them: split bills whole, and a refund on the day it came back, not in its
  /// purchase's bill, which the bank may have made already (owner, 29 Dec
  /// 2026). Never below 0.
  // shortcut: refunds beyond a bill's purchases are dropped, carry them into the next bill if that ever happens
  int get paidPaise => math.max(0, entries.fold(0, (sum, e) => sum + (e.isRefund ? -e.amountPaise : e.billPaise)));

  /// UPI, Credit Card and Cash, in that order, each with its total; a method
  /// with nothing is left out.
  List<(PaymentMethod, int)> get byMethod {
    final totals = <PaymentMethod, int>{};
    for (final e in entries) {
      totals[e.method] = (totals[e.method] ?? 0) + e.countedPaise;
    }
    return [
      for (final method in const [PaymentMethod.upi, PaymentMethod.creditCard, PaymentMethod.cash])
        if ((totals[method] ?? 0) > 0) (method, totals[method]!),
    ];
  }

  /// The purchases paid to one shop ([SpendingEntry.shopKey]).
  SpendingReport shop(String key) => SpendingReport([
    for (final e in entries)
      if (e.shopKey == key) e,
  ]);

  /// Each shop with something counted, largest first, leaving out
  /// [notShopCategoryIds]. The newest purchase gives its name and category.
  List<ShopSpending> get byShop {
    final shops = <String, ShopSpending>{};
    for (final e in entries) {
      final key = e.shopKey;
      if (key == null || e.notMine || notShopCategoryIds.contains(e.categoryId)) continue;
      final s = shops[key];
      shops[key] = ShopSpending(
        key: key,
        name: s?.name ?? e.merchant!.trim(),
        categoryId: s?.categoryId ?? e.categoryId,
        count: (s?.count ?? 0) + 1,
        paise: (s?.paise ?? 0) + e.countedPaise,
      );
    }
    return shops.values.where((s) => s.paise > 0).toList()..sort((a, b) => b.paise.compareTo(a.paise));
  }

  /// Account id → paise, for accounts with something counted.
  Map<String, int> get byAccount => _sum((e) => e.accountId);

  /// Category id → paise, largest first; categories with nothing are left
  /// out.
  List<(String, int)> get byCategory {
    final totals = _sum((e) => e.categoryId).entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in totals) (e.key, e.value)];
  }

  Map<String, int> _sum(String Function(SpendingEntry e) key) {
    final totals = <String, int>{};
    for (final e in entries) {
      if (e.isRefund) continue;
      totals[key(e)] = (totals[key(e)] ?? 0) + e.countedPaise;
    }
    return totals;
  }
}

/// One friend's share of a split bill, as the expense form sends it: who, by
/// name (added to Dues when new), and how much they will owe.
class BillShare {
  const BillShare({required this.person, required this.amountPaise});

  final String person;
  final int amountPaise;
}

/// A friend's share of a saved split bill, as the form loads it to change.
class SplitShare {
  const SplitShare({required this.person, required this.amountPaise, required this.paidBackPaise});

  final String person;
  final int amountPaise;

  /// What they have paid back of it, or had written off: the share can
  /// never go below this.
  final int paidBackPaise;
}
