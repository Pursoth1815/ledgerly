import 'dart:async';
import 'dart:math' as math;

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../capture_inbox/capture_inbox_engine.dart';
import '../capture_inbox/capture_types.dart';
import '../database/app_database.dart';
import '../ledger/ledger_defaults.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../ledger/rupees.dart';
import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';
import '../settings/card_bill_setting.dart';

part 'card_bills.g.dart';

final _log = Logger('core.card_bills');

/// The due date of a bill on [day] in [month] of [year], at local midnight.
/// A month too short for the day uses its last day (owner, 23 Nov 2026).
/// [month] may run past 12 or below 1.
DateTime billDueIn(int day, int year, int month) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > last ? last : day);
}

/// One credit card's bill (Phase 6, part 5; round 29 in
/// `docs/mockups/README.md`).
///
/// With the billing date on the 18th, the bill made on 18 Dec is that
/// card's expenses from 18 Nov to 17 Dec, both included, refunds taken off,
/// and the card's own "payment received" messages in those days pay it. As
/// on the bank's statement, what happens on a billing date belongs to the
/// next bill (owner, 13 Dec 2026, reversing 9 Dec 2026: the bank left a
/// spend on its billing date out of that day's statement). A refund that
/// comes while the bill is made and still owed lowers it, as the bank asks
/// for less (owner, 31 Dec 2026, reversing 29 Dec 2026). It is overdue
/// from the day after; there is no Paid
/// button (owner, 8 Dec 2026). In the code, [due] is the billing date. A
/// card with a due date (owner, 13 Dec 2026: days after the billing date)
/// is paid by [payBy] instead, and overdue only after it.
class CardBill {
  const CardBill({
    required this.card,
    required this.due,
    required this.from,
    required this.totalPaise,
    required this.paidPaise,
    this.expenses = 0,
    this.lastPaidAt,
    this.extraPaise = 0,
    this.entries = const [],
    this.lastTotalPaise = 0,
  });

  final LedgerAccount card;

  /// The billing date, at local midnight: the day after the bill's last
  /// day, and the day to pay it by.
  final DateTime due;

  /// The bill's first day: the last billing date.
  final DateTime from;

  /// The bill's last day: the day before the billing date.
  DateTime get lastDay => DateTime(due.year, due.month, due.day - 1);

  /// The day to pay it by: the card's due date, or the billing date when
  /// the card has none.
  DateTime get payBy => card.payBy(due);

  /// The card's expenses from [from] to [lastDay], with the refunds that
  /// come off this bill taken off.
  final int totalPaise;

  /// What its "payment received" messages from [from] to [lastDay] add up
  /// to.
  final int paidPaise;

  /// How many expenses it has, refunds not counted.
  final int expenses;

  /// When the last payment towards it came; null when none did.
  final DateTime? lastPaidAt;

  /// What was paid towards it beyond its expenses (B5): usually GST, a fee
  /// or an expense Loopd didn't see.
  final int extraPaise;

  /// What [totalPaise] is made of: its expenses, and the refunds that come
  /// off it, newest first.
  final List<SpendingEntry> entries;

  /// What the bill before it came to, for comparing; 0 when it had nothing.
  final int lastTotalPaise;

  /// [entries] for a list ([SpendingReport.listed]).
  List<SpendingEntry> get listed => SpendingReport(entries).listed;

  int get leftPaise => math.max(0, totalPaise - paidPaise);

  /// Nothing to pay: paid in full, or no expenses.
  bool get isPaid => paidPaise >= totalPaise;
}

/// Works out each card's bill from the ledger and the Review Inbox. It
/// saves nothing: a bill is worked out each time it is needed (owner, 8 Dec
/// 2026: for Today only).
class CardBills {
  CardBills(this._ledger, this._inbox, {DateTime Function()? clock, this._paid}) : _clock = clock ?? DateTime.now;

  final LedgerEngine _ledger;
  final CaptureInboxEngine _inbox;
  final DateTime Function() _clock;

  /// The bills the owner marked as paid; without it, none is.
  final CardBillsPaidStore? _paid;

  Future<bool> _isMarked(LedgerAccount card, DateTime billingDate) async =>
      (await _paid?.marked())?.contains(CardBillsPaidStore.keyOf(card.id, billingDate)) ?? false;

  /// Marks [bill] as paid (owner, 9 Dec 2026), such as one paid before
  /// Loopd saw its payment: it leaves Today, its notification is taken
  /// away, and nothing of it carries into the next bill.
  Future<void> markPaid(CardBill bill) async => _paid?.mark(bill.card.id, bill.due);

  /// Undoes [markPaid].
  Future<void> unmarkPaid(CardBill bill) async => _paid?.unmark(bill.card.id, bill.due);

  /// An event after a bill is marked as paid or unmarked.
  Stream<void> watchMarks() => _paid?.watchChanges() ?? const Stream.empty();

  /// [card]'s bill made on billing date [due]; null when the card has no
  /// billing date.
  ///
  /// Payments are counted in the order they came. One that came after the
  /// last billing date pays what was left of that bill first, and what the
  /// payment that clears it adds beyond that is the last bill's extra (B5:
  /// the owner pays the statement, fees and all, just after the billing
  /// date). Only what comes after counts towards this bill. What came in on
  /// [due]'s day or later counts towards the next one, as on the bank's
  /// statement (owner, 13 Dec 2026).
  Future<CardBill?> billDue(LedgerAccount card, DateTime due) async {
    final day = card.billDueDay;
    if (day == null) return null;
    // The bill after it says which later refunds came off this one.
    final after = await _settle(card, day, billDueIn(day, due.year, due.month + 1), depth: 3);
    final settled = after.before!;
    final marked = await _isMarked(card, due);
    final total = settled.total - after.lastRefunds.fold<int>(0, (sum, refund) => sum + refund.amountPaise);
    return CardBill(
      card: card,
      due: due,
      from: settled.from,
      totalPaise: total,
      paidPaise: marked ? total : settled.paid,
      expenses: settled.expenses,
      lastPaidAt: marked ? null : settled.lastPaidAt,
      extraPaise: marked ? 0 : math.max(0, settled.paid - total),
      // The later ones came after everything on it.
      entries: [...after.lastRefunds.reversed, ...settled.entries],
      lastTotalPaise: math.max(
        0,
        settled.before!.total - settled.lastRefunds.fold<int>(0, (sum, refund) => sum + refund.amountPaise),
      ),
    );
  }

  /// [card]'s bill made on [billed]: its expenses and the payments that came
  /// from the last billing date to the day before [billed], as on the bank's
  /// statement, which leaves out the billing date's. [depth] is how many
  /// bills before it are settled first, for what they left to pay.
  ///
  /// Payments and refunds are taken in the order they came. While the last
  /// bill is still owed, a refund comes off it, as the bank does (owner,
  /// 31 Dec 2026: the amount to pay went down by two refunds that came after
  /// the statement), and only the rest off this one. A refund of something
  /// bought on this bill stays here.
  Future<_Settled> _settle(LedgerAccount card, int day, DateTime billed, {int depth = 2}) async {
    final last = billDueIn(day, billed.year, billed.month - 1);
    final from = last;
    final spending = (await _ledger.spending(from, billed)).only(card.id);
    final bought = [
      for (final entry in spending.entries)
        if (!entry.isRefund) entry,
    ];
    final before = depth > 0 ? await _settle(card, day, last, depth: depth - 1) : null;
    // What the last bill still owed at the end of its last day. One marked
    // as paid still takes the payments made for it by its pay-by day, so
    // they never count towards this bill: the owner pays the statement,
    // cashback taken off, and marks the little left as paid (owner, 19 Dec
    // 2026). After that day what it owes is let go, and nothing of it
    // carries into this bill (owner, 9 Dec 2026).
    var owed = before == null ? 0 : math.max(0, before.total - before.paid);
    final payBy = card.payBy(last);
    final markedUntil = await _isMarked(card, last) ? DateTime(payBy.year, payBy.month, payBy.day + 1) : null;
    var paid = 0;
    var lateExtra = 0;
    DateTime? lastPaidAt;
    DateTime? lateExtraAt;
    DateTime? latePaidAt;
    final payments = await _inbox.cardBillPaymentList(card.id, last, billed);
    // Marked as paid, the last bill takes only the refunds that came before
    // its last payment, so none that comes after is lost.
    final lastPayment = markedUntil == null
        ? null
        : payments.where((payment) => payment.at.isBefore(markedUntil)).lastOrNull?.at;
    final firstDay = _date(from);
    final refunds = <SpendingEntry>[];
    final lastRefunds = <SpendingEntry>[];
    final waiting = [
      for (final entry in spending.entries.reversed)
        if (entry.isRefund) entry,
    ];
    void takeRefunds({DateTime? until}) {
      while (waiting.isNotEmpty && (until == null || waiting.first.occurredAt.isBefore(until))) {
        final refund = waiting.removeAt(0);
        final toLast =
            (refund.originalDate ?? '').compareTo(firstDay) < 0 &&
                (markedUntil == null || (lastPayment != null && refund.occurredAt.isBefore(lastPayment)))
            ? math.min(owed, refund.amountPaise)
            : 0;
        owed -= toLast;
        if (toLast > 0) lastRefunds.add(refund.refundPart(toLast));
        if (refund.amountPaise > toLast) refunds.add(refund.refundPart(refund.amountPaise - toLast));
      }
    }

    for (final payment in payments) {
      takeRefunds(until: payment.at);
      if (markedUntil != null && !payment.at.isBefore(markedUntil)) owed = 0;
      if (owed > 0) {
        latePaidAt = payment.at;
        if (payment.paise <= owed) {
          owed -= payment.paise;
          continue;
        }
        lateExtra = payment.paise - owed;
        lateExtraAt = payment.at;
        owed = 0;
        continue;
      }
      paid += payment.paise;
      lastPaidAt = payment.at;
    }
    takeRefunds();
    final entries = SpendingReport([...bought, ...refunds]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)));
    return _Settled(
      from: from,
      // A split bill paid with the card counts whole: the friends' shares
      // are on the card's bill too (round 49).
      total: entries.paidPaise,
      expenses: bought.length,
      entries: entries.entries,
      before: before,
      lastRefunds: lastRefunds,
      paid: paid,
      lastPaidAt: lastPaidAt,
      lastOwes: owed,
      lastExtra: lateExtra,
      lastExtraAt: lateExtraAt,
      lastPaidLateAt: latePaidAt,
    );
  }

  /// Each card's next bill to pay, in the order the cards are listed; a
  /// card without a billing date has none. Without a due date, the bill
  /// made on the next billing date, today's included. With one, the last
  /// bill made while it is still to pay and its due date has not passed,
  /// else the next.
  Future<List<CardBill>> nextBills() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final bills = <CardBill>[];
    for (final card in await _ledger.accounts(AccountKind.creditCard)) {
      if (card.billPayDays == null) {
        if (card.nextBillDue(now) case final due?) {
          if (await billDue(card, due) case final bill?) bills.add(bill);
        }
      } else if (await _bothBills(card, now) case final both?) {
        bills.add(both.lastOwes > 0 && !today.isAfter(both.last.payBy) ? _owing(both) : both.next);
      }
    }
    return bills;
  }

  /// The last bill, with what it still owes after the payments that came
  /// since its billing date.
  static CardBill _owing(({CardBill last, CardBill next, int lastOwes, DateTime? lastPaidLateAt}) both) {
    final last = both.last;
    return CardBill(
      card: last.card,
      due: last.due,
      from: last.from,
      totalPaise: last.totalPaise,
      paidPaise: last.totalPaise - both.lastOwes,
      expenses: last.expenses,
      entries: last.entries,
      lastPaidAt: both.lastPaidLateAt ?? last.lastPaidAt,
    );
  }

  /// [card]'s last bill (made on the last billing date) and next one, with
  /// what each was paid beyond its expenses; null without a billing date.
  Future<({CardBill last, CardBill next, int lastOwes, DateTime? lastPaidLateAt})?> _bothBills(
    LedgerAccount card,
    DateTime now,
  ) async {
    final day = card.billDueDay;
    final due = card.nextBillDue(now);
    if (day == null || due == null) return null;
    final lastDue = billDueIn(day, due.year, due.month - 1);
    final next = await billDue(card, due);
    final last = await billDue(card, lastDue);
    if (next == null || last == null) return null;
    final lastMarked = await _isMarked(card, lastDue);
    // The next bill's payments settle what the last one left, and what was
    // paid beyond it.
    final settled = await _settle(card, day, due);
    return (
      last: CardBill(
        card: card,
        due: last.due,
        from: last.from,
        totalPaise: last.totalPaise,
        paidPaise: last.paidPaise,
        expenses: last.expenses,
        lastPaidAt: last.lastPaidAt,
        entries: last.entries,
        extraPaise: lastMarked ? 0 : last.extraPaise + settled.lastExtra,
      ),
      next: next,
      lastOwes: lastMarked ? 0 : settled.lastOwes,
      lastPaidLateAt: settled.lastExtraAt ?? settled.lastPaidLateAt,
    );
  }

  /// Keeps each card bill paid more than its expenses waiting in the Review
  /// Inbox as an adjustment (B5, B6), never saved without the owner: the
  /// last bill and the next one, whose extra can still change until its
  /// billing date. A bill with no expenses has none: its payment was most
  /// likely for a bill Loopd never saw. True when anything changed.
  Future<bool> syncAdjustments() async {
    final now = _clock();
    var changed = false;
    final categories = {for (final category in await _ledger.categories()) category.id};
    final categoryId = categories.contains(billsCategoryId) ? billsCategoryId : miscCategoryId;
    for (final card in await _ledger.accounts(AccountKind.creditCard)) {
      final both = await _bothBills(card, now);
      if (both == null) continue;
      for (final (bill, at) in [(both.last, both.lastPaidLateAt), (both.next, both.next.lastPaidAt)]) {
        final extra = bill.totalPaise > 0 ? bill.extraPaise : 0;
        final paidAt = at ?? bill.lastPaidAt ?? now;
        // Dated within the bill, so once saved it is one of its expenses.
        // On the bill's last day at the latest, so it stays this bill's.
        final lastMoment = DateTime(bill.lastDay.year, bill.lastDay.month, bill.lastDay.day, 23, 59);
        changed |= await _inbox.keepBillAdjustment(
          accountId: card.id,
          billingDate: bill.due,
          extraPaise: extra,
          at: paidAt.isAfter(lastMoment) ? lastMoment : paidAt,
          payee: '${card.nickname} card bill adjustment',
          categoryId: categoryId,
          text:
              'You paid ${formatRupees(bill.totalPaise + extra)}; your expenses from ${_day(bill.from)} to '
              '${_day(bill.lastDay)} come to ${formatRupees(bill.totalPaise)}.',
        );
      }
    }
    return changed;
  }

  /// The bills Today shows (mockups B1 to B5), in the order the cards are
  /// listed: from 1 day before the billing date, or sooner once part of it
  /// is paid, until it is paid in full. A bill not paid by its billing date
  /// stays, overdue, until a payment pays it or the next bill takes its
  /// place, or it is marked as paid. A bill paid more than its expenses
  /// shows while its adjustment waits (B5).
  ///
  /// A card with a due date (round 39, D3) shows its bill from the day
  /// after the billing date, when the bank has made it, until it is paid:
  /// due on its due date, and overdue only after it.
  Future<List<TodayBill>> todayBills() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final shown = <TodayBill>[];
    for (final card in await _ledger.accounts(AccountKind.creditCard)) {
      final both = await _bothBills(card, now);
      if (both == null) continue;
      final (:last, :next, :lastOwes, lastPaidLateAt: _) = both;
      // Paid more: while its adjustment waits.
      final adjusted = [
        for (final bill in [last, next])
          if (bill.extraPaise > 0 && bill.totalPaise > 0)
            if (await _inbox.waitingBillAdjustment(card.id, bill.due) case final item?) (bill, item),
      ].firstOrNull;
      if (adjusted case (final bill, final item)) {
        shown.add(TodayBill(bill, TodayBillState.paidMore, today: today, adjustment: item));
        continue;
      }
      if (card.billPayDays != null) {
        if (lastOwes <= 0) continue;
        final owing = _owing(both);
        final state = switch (_daysBetween(today, owing.payBy)) {
          < 0 => TodayBillState.overdue,
          _ when owing.paidPaise > 0 => TodayBillState.partPaid,
          0 => TodayBillState.dueToday,
          1 => TodayBillState.dueTomorrow,
          _ => TodayBillState.billed,
        };
        shown.add(TodayBill(owing, state, today: today));
        continue;
      }
      final daysLeft = _daysBetween(today, next.due);
      if (!next.isPaid) {
        final state = switch (daysLeft) {
          _ when next.paidPaise > 0 => TodayBillState.partPaid,
          0 => TodayBillState.dueToday,
          1 => TodayBillState.dueTomorrow,
          _ => null,
        };
        if (state != null) {
          shown.add(TodayBill(next, state, today: today));
          continue;
        }
      }
      // The last bill, when it is still not paid.
      if (lastOwes <= 0) continue;
      shown.add(TodayBill(_owing(both), TodayBillState.overdue, today: today));
    }
    return shown;
  }

  /// [todayBills], again after every change.
  Stream<List<TodayBill>> watchTodayBills() => _watch(todayBills);

  /// Card [cardId]'s bill made on [due], again after every change; null for
  /// a removed card or one without that billing date.
  Stream<CardBill?> watchBill(String cardId, DateTime due) => _watch(() async {
    final card = await _ledger.getAccount(cardId);
    final day = card?.billDueDay;
    if (card == null || day == null || billDueIn(day, due.year, due.month) != due) return null;
    return billDue(card, due);
  });

  /// Each card's bill running on [day], by card, again after every change.
  Stream<Map<String, CardBill>> watchRunning(DateTime day) => _watch(
    () async => {
      for (final card in await _ledger.accounts(AccountKind.creditCard))
        // On its billing date the next bill has started.
        if (card.billLast(day) case final last?)
          card.id: ?await billDue(card, DateTime(last.year, last.month, last.day + 1)),
    },
  );

  /// [read], again after every change to the cards, their expenses or their
  /// payments.
  Stream<T> _watch<T>(Future<T> Function() read) {
    final changes = StreamController<void>();
    final watching = <StreamSubscription<void>>[];
    changes
      ..onListen = () {
        watching
          ..add(_ledger.watchChanges().listen(changes.add, onError: changes.addError))
          ..add(_inbox.watchChanges().listen(changes.add, onError: changes.addError))
          ..add(watchMarks().listen(changes.add, onError: changes.addError));
      }
      ..onCancel = () async {
        for (final watch in watching) {
          await watch.cancel();
        }
        watching.clear();
        await changes.close();
      };
    return changes.stream.asyncMap((_) => read());
  }

  static int _daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}

/// What Today's card says about a bill (mockups B1 to B4).
enum TodayBillState {
  /// B1: due tomorrow, nothing paid yet.
  dueTomorrow,

  /// B2: due today, nothing paid yet.
  dueToday,

  /// B3: its due date has passed and it is not paid in full.
  overdue,

  /// B4: part of it is paid, and the due date has not passed.
  partPaid,

  /// B5: paid more than its expenses; its adjustment waits.
  paidMore,

  /// D3: made on its billing date, nothing paid yet, and its due date more
  /// than a day away (a card with a due date only).
  billed,
}

/// A bill on Today (mockups B1 to B4).
class TodayBill {
  const TodayBill(this.bill, this.state, {required this.today, this.adjustment});

  final CardBill bill;
  final TodayBillState state;

  /// The waiting adjustment for what was paid beyond the expenses (B5).
  final InboxItem? adjustment;

  /// The day it was worked out for.
  final DateTime today;

  /// Days until the day to pay it by; below 0 once it has passed.
  int get daysLeft => CardBills._daysBetween(today, bill.payBy);
}

/// When the due-day notification comes: 11:30 am (owner, 1 Jan 2027).
const billNoticeMinute = 11 * 60 + 30;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _day(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// The card as the notification names it: "YES BANK ••4417".
String _cardLine(LedgerAccount card) {
  final parts = [?card.bankName, if (card.last4 != null) '••${card.last4}'];
  return parts.isEmpty ? card.nickname : parts.join(' ');
}

/// The due-day notification for [bill] (mockup A8, `CardBillReminder.dc.html`),
/// on the day to pay it by; null when there is nothing to pay.
BillNotice? billNotice(CardBill bill) {
  if (bill.isPaid) return null;
  final name = bill.card.nickname;
  final span = 'from ${_day(bill.from)} to ${_day(bill.lastDay)}';
  final card = _cardLine(bill.card);
  final (title, text) = bill.paidPaise == 0
      ? (
          '$name bill is due today · ${formatRupees(bill.totalPaise)}',
          'Your expenses on $card $span. Pay it in your bank or card app.',
        )
      : (
          '$name bill is due today · ${formatRupees(bill.leftPaise)} left',
          'You paid ${formatRupees(bill.paidPaise)} of ${formatRupees(bill.totalPaise)}, your expenses on $card $span.',
        );
  return BillNotice(
    accountId: bill.card.id,
    date: _date(bill.payBy),
    minute: billNoticeMinute,
    title: title,
    text: text,
    version: '$title\u0001$text',
  );
}

/// Keeps Kotlin's due-day notifications the same as the bills (mockup A8),
/// as the journey reminders do (ADR 0008): every time the cards, their
/// expenses or their payments change, it sends each card's next bill. Kotlin
/// sets an alarm clock for 11:30 am on the due date and shows it then, even
/// while Loopd is closed. A bill paid in full, or with nothing on it, is
/// left out, and its notification is taken away.
class BillReminders {
  BillReminders(this._platform, this._bills, this._ledger, this._inbox);

  final JourneyPlatform _platform;
  final CardBills _bills;
  final LedgerEngine _ledger;
  final CaptureInboxEngine _inbox;
  final List<StreamSubscription<void>> _watching = [];
  String? _sent;
  bool _busy = false;
  bool _again = false;

  /// Starts watching; again does nothing. Without Kotlin it still keeps
  /// the card bill adjustments (B5).
  void start() {
    if (_watching.isNotEmpty) return;
    void onError(Object error) => _log.warning('watch_failed type=${error.runtimeType}');
    _watching
      ..add(_ledger.watchChanges().listen((_) => unawaited(refresh()), onError: onError))
      ..add(_inbox.watchChanges().listen((_) => unawaited(refresh()), onError: onError))
      ..add(_bills.watchMarks().listen((_) => unawaited(refresh()), onError: onError));
  }

  /// Works the bills out again, such as when Loopd comes back on a new day:
  /// keeps each bill paid more waiting as an adjustment (B5), then sends
  /// the notifications.
  Future<void> refresh() async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _bills.syncAdjustments();
        if (!_platform.isAvailable) continue;
        await _send([for (final bill in await _bills.nextBills()) ?billNotice(bill)]);
      } while (_again);
    } on Object catch (error) {
      _log.warning('bills_failed type=${error.runtimeType}');
    } finally {
      _busy = false;
    }
  }

  Future<void> _send(List<BillNotice> notices) async {
    final key = [for (final notice in notices) '${notice.accountId}:${notice.date}:${notice.version}'].join(',');
    if (key == _sent) return;
    _sent = key;
    try {
      await _platform.syncBills(notices);
    } on Object catch (error) {
      _sent = null;
      _log.warning('sync_failed type=${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    for (final watching in _watching) {
      await watching.cancel();
    }
    _watching.clear();
    _sent = null;
  }
}

/// The bills for an engine that has only the database (the headless one).
CardBills cardBillsFor(AppDatabase database) {
  final ledger = LedgerEngine(database);
  return CardBills(ledger, CaptureInboxEngine(database, ledger), paid: CardBillsPaidStore(database));
}

@Riverpod(keepAlive: true)
CardBills cardBills(Ref ref) => CardBills(
  ref.watch(ledgerEngineProvider),
  ref.watch(captureInboxEngineProvider),
  paid: CardBillsPaidStore(ref.watch(appDatabaseProvider)),
);

@Riverpod(keepAlive: true)
BillReminders billReminders(Ref ref) {
  final reminders = BillReminders(
    ref.watch(journeyPlatformProvider),
    ref.watch(cardBillsProvider),
    ref.watch(ledgerEngineProvider),
    ref.watch(captureInboxEngineProvider),
  );
  ref.onDispose(reminders.stop);
  return reminders;
}

/// One bill settled against its payments (see [CardBills.billDue]).
class _Settled {
  const _Settled({
    required this.from,
    required this.total,
    required this.expenses,
    required this.entries,
    required this.before,
    required this.lastRefunds,
    required this.paid,
    required this.lastPaidAt,
    required this.lastOwes,
    required this.lastExtra,
    required this.lastExtraAt,
    required this.lastPaidLateAt,
  });

  final DateTime from;
  final int total;
  final int expenses;

  /// Its expenses and the refunds that come off it, newest first.
  final List<SpendingEntry> entries;

  /// The last bill, settled the same way; null when it was not needed.
  final _Settled? before;

  /// The refunds that came after the last bill was made and come off it,
  /// oldest first.
  final List<SpendingEntry> lastRefunds;

  /// What was paid towards it, after the last bill's part.
  final int paid;
  final DateTime? lastPaidAt;

  /// What the last bill still owes after these payments.
  final int lastOwes;

  /// What the payment that cleared the last bill added beyond it, and when.
  final int lastExtra;
  final DateTime? lastExtraAt;

  /// When the last payment towards the last bill came.
  final DateTime? lastPaidLateAt;
}
