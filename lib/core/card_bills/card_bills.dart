import 'dart:async';
import 'dart:math' as math;

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../capture_inbox/capture_inbox_engine.dart';
import '../database/app_database.dart';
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
/// card's expenses from 19 Nov to 18 Dec, both included, refunds taken off
/// (owner, 9 Dec 2026). The card's own "payment received" messages in those
/// days pay it, and it is overdue from the day after; there is no Paid
/// button (owner, 8 Dec 2026). In the code, [due] is the billing date: the
/// owner pays by it.
class CardBill {
  const CardBill({
    required this.card,
    required this.due,
    required this.from,
    required this.totalPaise,
    required this.paidPaise,
    this.expenses = 0,
    this.lastPaidAt,
  });

  final LedgerAccount card;

  /// The billing date, at local midnight: the bill's last day, and the day
  /// to pay it by.
  final DateTime due;

  /// The bill's first day: the day after the last billing date.
  final DateTime from;

  /// The bill's last day: the billing date itself.
  DateTime get lastDay => due;

  /// The card's expenses from [from] to [lastDay], refunds taken off.
  final int totalPaise;

  /// What its "payment received" messages from [from] to [due] add up to.
  final int paidPaise;

  /// How many expenses it has, refunds not counted.
  final int expenses;

  /// When the last payment towards it came; null when none did.
  final DateTime? lastPaidAt;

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
  /// billing date. What came in after [due]'s day is not counted as paid
  /// towards it.
  ///
  /// A payment that came after the last billing date pays what was left of
  /// that bill first, so paying a bill late does not pay the next one too.
  Future<CardBill?> billDue(LedgerAccount card, DateTime due) async {
    final day = card.billDueDay;
    if (day == null) return null;
    final last = billDueIn(day, due.year, due.month - 1);
    final from = _nextDay(last);
    final spending = (await _ledger.spending(from, _nextDay(due))).only(card.id);
    final paidUntil = _min(_clock(), _nextDay(due));
    final payments = await _inbox.cardBillPayments(card.id, from, paidUntil);
    final owed = await _leftAtDue(card, day, last);
    final marked = await _isMarked(card, due);
    return CardBill(
      card: card,
      due: due,
      from: from,
      totalPaise: spending.totalPaise,
      paidPaise: marked ? spending.totalPaise : math.max(0, payments.paise - owed),
      expenses: spending.entries.where((entry) => !entry.isRefund).length,
      lastPaidAt: payments.paise > owed ? payments.last : null,
    );
  }

  /// What was left to pay of [card]'s bill made on [billed] at the end of
  /// that day.
  Future<int> _leftAtDue(LedgerAccount card, int day, DateTime billed) async {
    if (await _isMarked(card, billed)) return 0;
    final from = _nextDay(billDueIn(day, billed.year, billed.month - 1));
    final total = (await _ledger.spending(from, _nextDay(billed))).only(card.id).totalPaise;
    if (total <= 0) return 0;
    final paid = await _inbox.cardBillPaid(card.id, from, _nextDay(billed));
    return math.max(0, total - paid);
  }

  /// Each card's next bill, today's included, in the order the cards are
  /// listed; a card without a due day has none.
  Future<List<CardBill>> nextBills() async {
    final now = _clock();
    return [
      for (final card in await _ledger.accounts(AccountKind.creditCard))
        if (card.nextBillDue(now) case final due?) ?await billDue(card, due),
    ];
  }

  /// The bills Today shows (mockups B1 to B4), in the order the cards are
  /// listed: from 1 day before the billing date, or sooner once part of it
  /// is paid, until it is paid in full. A bill not paid by its billing date
  /// stays, overdue, until a payment pays it or the next bill takes its
  /// place, or it is marked as paid.
  Future<List<TodayBill>> todayBills() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final shown = <TodayBill>[];
    for (final card in await _ledger.accounts(AccountKind.creditCard)) {
      final day = card.billDueDay;
      final due = card.nextBillDue(now);
      if (day == null || due == null) continue;
      final next = await billDue(card, due);
      final daysLeft = _daysBetween(today, due);
      if (next != null && !next.isPaid) {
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
      final last = billDueIn(day, due.year, due.month - 1);
      final owed = await _leftAtDue(card, day, last);
      if (owed <= 0) continue;
      final late = await _inbox.cardBillPayments(card.id, _nextDay(last), _nextDay(now));
      if (late.paise >= owed) continue;
      final bill = await billDue(card, last);
      if (bill == null) continue;
      shown.add(
        TodayBill(
          CardBill(
            card: card,
            due: last,
            from: bill.from,
            totalPaise: bill.totalPaise,
            paidPaise: bill.totalPaise - owed + late.paise,
            expenses: bill.expenses,
            lastPaidAt: late.last ?? bill.lastPaidAt,
          ),
          TodayBillState.overdue,
          today: today,
        ),
      );
    }
    return shown;
  }

  /// [todayBills], again after every change to the cards, their expenses
  /// or their payments.
  Stream<List<TodayBill>> watchTodayBills() {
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
    return changes.stream.asyncMap((_) => todayBills());
  }

  static DateTime _nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

  static int _daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  static DateTime _min(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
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
}

/// A bill on Today (mockups B1 to B4).
class TodayBill {
  const TodayBill(this.bill, this.state, {required this.today});

  final CardBill bill;
  final TodayBillState state;

  /// The day it was worked out for.
  final DateTime today;

  /// Days until the due date; below 0 once it has passed.
  int get daysLeft => CardBills._daysBetween(today, bill.due);
}

/// When the due-day notification comes: 9:00 am (owner, 23 Nov 2026).
const billNoticeMinute = 9 * 60;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _day(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// The card as the notification names it: "YES BANK ••4417".
String _cardLine(LedgerAccount card) {
  final parts = [?card.bankName, if (card.last4 != null) '••${card.last4}'];
  return parts.isEmpty ? card.nickname : parts.join(' ');
}

/// The due-day notification for [bill] (mockup A8, `CardBillReminder.dc.html`);
/// null when there is nothing to pay.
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
    date: _date(bill.due),
    minute: billNoticeMinute,
    title: title,
    text: text,
    version: '$title\u0001$text',
  );
}

/// Keeps Kotlin's due-day notifications the same as the bills (mockup A8),
/// as the journey reminders do (ADR 0008): every time the cards, their
/// expenses or their payments change, it sends each card's next bill. Kotlin
/// sets an alarm clock for 9:00 am on the due date and shows it then, even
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

  /// Starts sending; again does nothing.
  void start() {
    if (!_platform.isAvailable || _watching.isNotEmpty) return;
    void onError(Object error) => _log.warning('watch_failed type=${error.runtimeType}');
    _watching
      ..add(_ledger.watchChanges().listen((_) => unawaited(refresh()), onError: onError))
      ..add(_inbox.watchChanges().listen((_) => unawaited(refresh()), onError: onError))
      ..add(_bills.watchMarks().listen((_) => unawaited(refresh()), onError: onError));
  }

  /// Works the bills out again, such as when Loopd comes back on a new day.
  Future<void> refresh() async {
    if (!_platform.isAvailable) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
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
