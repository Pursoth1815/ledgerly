import 'dart:async';
import 'dart:math' as math;

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../capture_inbox/capture_inbox_engine.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../ledger/rupees.dart';
import '../platform/journey_platform.dart';
import '../platform/platform_api.g.dart';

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
/// With the due day on the 18th, the bill due on 18 Dec is that card's
/// expenses from 18 Nov to 17 Dec, refunds taken off. The card's own
/// "payment received" messages since the last due date pay it; there is no
/// Paid button (owner, 8 Dec 2026).
class CardBill {
  const CardBill({
    required this.card,
    required this.due,
    required this.from,
    required this.totalPaise,
    required this.paidPaise,
  });

  final LedgerAccount card;

  /// The due date, at local midnight.
  final DateTime due;

  /// The first day of the bill: the last due date.
  final DateTime from;

  /// The bill's last day: the day before the due date.
  DateTime get lastDay => DateTime(due.year, due.month, due.day - 1);

  /// The card's expenses from [from] to [lastDay], refunds taken off.
  final int totalPaise;

  /// What its "payment received" messages since the last due date add up
  /// to.
  final int paidPaise;

  int get leftPaise => math.max(0, totalPaise - paidPaise);

  /// Nothing to pay: paid in full, or no expenses.
  bool get isPaid => paidPaise >= totalPaise;
}

/// Works out each card's bill from the ledger and the Review Inbox. It
/// saves nothing: a bill is worked out each time it is needed (owner, 8 Dec
/// 2026: for Today only).
class CardBills {
  CardBills(this._ledger, this._inbox, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final LedgerEngine _ledger;
  final CaptureInboxEngine _inbox;
  final DateTime Function() _clock;

  /// [card]'s bill due on [due]; null when the card has no due day. What
  /// came in after [due]'s day is not counted as paid towards it.
  Future<CardBill?> billDue(LedgerAccount card, DateTime due) async {
    final day = card.billDueDay;
    if (day == null) return null;
    final from = billDueIn(day, due.year, due.month - 1);
    final spending = await _ledger.spending(from, due);
    final paidUntil = _min(_clock(), DateTime(due.year, due.month, due.day + 1));
    final paid = await _inbox.cardBillPaid(card.id, DateTime(from.year, from.month, from.day + 1), paidUntil);
    return CardBill(card: card, due: due, from: from, totalPaise: spending.only(card.id).totalPaise, paidPaise: paid);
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

  static DateTime _min(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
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
      ..add(_inbox.watchChanges().listen((_) => unawaited(refresh()), onError: onError));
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
CardBills cardBills(Ref ref) => CardBills(ref.watch(ledgerEngineProvider), ref.watch(captureInboxEngineProvider));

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
