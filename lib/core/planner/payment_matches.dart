import '../ledger/ledger_types.dart';
import 'planner_types.dart';

/// Which saved expense paid which Agenda payment (Phase 12, part 1, PR B).
/// Pure rules: nothing here is saved.
///
/// The same shop and the same amount close a payment. When only one of them
/// is the same, or more than one payment fits, the owner is asked once.

/// How early a payment can be paid and still be this one: 7 days, 3 for a
/// weekly one, and never so early that it could be the time before.
int earlyDays(Task payment) => switch (payment.repeat) {
  TaskRepeat.daily => 0,
  TaskRepeat.weekly => 3,
  TaskRepeat.days => ((payment.every - 1) ~/ 2).clamp(0, 7),
  _ => 7,
};

/// The first day something paid counts for [payment]. It has no last day: one
/// paid late still counts.
DateTime firstPaidDay(Task payment) =>
    DateTime(payment.due.year, payment.due.month, payment.due.day - earlyDays(payment));

/// What a payment out has in common with an Agenda payment.
class PaymentFit {
  const PaymentFit({required this.sameShop, required this.sameAmount});

  final bool sameShop;
  final bool sameAmount;

  bool get isExact => sameShop && sameAmount;
}

/// How what was paid to [shop] on [day] fits [payment]; null when it cannot be
/// it. The shop is the one learnt from a "Yes", or its name and the payment's
/// have the same words: "Skytel" and "Skytel recharge".
PaymentFit? fitOf(Task payment, {required String? shop, required int paise, required DateTime day}) {
  if (taskDay(day).isBefore(firstPaidDay(payment))) return null;
  final key = SpendingEntry.shopKeyOf(shop);
  final fit = PaymentFit(
    sameShop: key != null && (key == payment.shopKey || sameShop(payment.title, key)),
    // What the bank said it will take this time is its amount too.
    sameAmount: paise == payment.amountPaise || paise == payment.bank?.amountPaise,
  );
  return fit.sameShop || fit.sameAmount ? fit : null;
}

final _notWord = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

/// Whether every word of one name is in the other.
bool sameShop(String a, String b) {
  Set<String> words(String name) => {
    for (final word in name.toLowerCase().split(_notWord))
      if (word.isNotEmpty) word,
  };
  final (x, y) = (words(a), words(b));
  return x.isNotEmpty && y.isNotEmpty && (x.containsAll(y) || y.containsAll(x));
}

/// "Was this Lakeflix?", or with several [payments], "Which one was it?"
/// (mockups 26b and 26c).
class PaymentQuestion {
  const PaymentQuestion(this.expense, this.payments);

  final SpendingEntry expense;
  final List<Task> payments;

  /// The payment asked about, when there is only one.
  Task? get only => payments.length == 1 ? payments.single : null;
}

/// What the expenses close, and the first question to ask; the others wait
/// for its answer.
typedef MatchPlan = ({List<(Task, SpendingEntry)> closes, PaymentQuestion? question});

/// How long ago another purchase at a shop still means the owner buys other
/// things there.
const otherPurchases = Duration(days: 90);

/// Matches [open] payments with the [spending] saved since each was added.
/// [linked] expenses are a payment's already, and [refused] ones are not one.
MatchPlan planMatches(
  List<Task> open,
  List<SpendingEntry> spending, {
  Set<String> linked = const {},
  Set<String> refused = const {},
}) {
  final free = [
    for (final entry in spending)
      if (!entry.isRefund && !linked.contains(entry.id)) entry,
  ]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
  final asked = [
    for (final entry in free)
      if (!refused.contains(entry.id)) entry,
  ];
  final closes = <(Task, SpendingEntry)>[];
  bool isOpen(Task payment) => !closes.any((close) => close.$1.id == payment.id);
  bool isFree(SpendingEntry entry) => !closes.any((close) => close.$2.id == entry.id);

  // What was saved before a payment was added is never matched by itself.
  bool after(Task payment, SpendingEntry entry) => !(entry.savedAt?.isBefore(payment.createdAt) ?? true);
  List<(Task, PaymentFit)> fitsOf(SpendingEntry entry) => [
    for (final payment in open)
      if (isOpen(payment) && after(payment, entry))
        if (fitOf(payment, shop: entry.merchant, paise: entry.billPaise, day: entry.occurredAt.toLocal())
            case final fit?)
          (payment, fit),
  ];

  // The same shop and amount first, so none of them is asked about.
  for (final entry in asked) {
    final exact = [
      for (final (payment, fit) in fitsOf(entry))
        if (fit.isExact) payment,
    ];
    if (exact.length == 1) closes.add((exact.single, entry));
  }

  bool buysOther(Task payment, SpendingEntry entry) => free.any(
    (other) =>
        other.id != entry.id &&
        isFree(other) &&
        other.shopKey == entry.shopKey &&
        after(payment, other) &&
        entry.occurredAt.difference(other.occurredAt).abs() <= otherPurchases,
  );
  PaymentQuestion? question;
  for (final entry in asked) {
    if (!isFree(entry)) continue;
    final fits = fitsOf(entry);
    if (fits.isEmpty) continue;
    if (fits case [(final payment, PaymentFit(sameShop: true))]
        when payment.amountVaries && !buysOther(payment, entry)) {
      closes.add((payment, entry));
      continue;
    }
    // With the shop and the amount the same for some, only those are asked.
    final exact = [
      for (final (payment, fit) in fits)
        if (fit.isExact) payment,
    ];
    question ??= PaymentQuestion(entry, exact.isEmpty ? [for (final (payment, _) in fits) payment] : exact);
  }
  // A payment closed since is not asked about.
  if (question != null && !question.payments.every(isOpen)) question = null;
  return (closes: closes, question: question);
}
