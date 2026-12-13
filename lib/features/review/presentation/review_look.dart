import 'package:flutter/widgets.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/capture_inbox/payment_notices.dart';
import '../../../core/ledger/banks.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/loopd_colors.dart';

/// One bank's group in the Review Inbox and the import summary (mockups
/// `ReviewImport.dc.html` S5 and `SmsSetup.dc.html` S4b).
class BankGroup {
  BankGroup({required this.code, required this.name, required this.colour, required this.items});

  /// The code its accounts are saved with, such as YESBNK.
  final String code;

  /// "YES BANK", or the sender code for a bank that is not listed.
  final String name;

  /// The bank's card colour as 0xAARRGGBB; null for one that is not listed.
  final int? colour;
  final List<InboxItem> items;

  /// "YES", "Federal", "SBI": short enough for a filter chip.
  String get shortName {
    final open = name.indexOf('(');
    if (open >= 0 && name.endsWith(')')) return name.substring(open + 1, name.length - 1);
    return name.replaceFirst(RegExp(r'\s+bank$', caseSensitive: false), '').trim();
  }

  bool get needsLook => items.any((item) => item.state == InboxState.needsLook);

  /// How many can be saved with one tap.
  int get readyCount => items.where((item) => item.state == InboxState.ready).length;

  /// What its spending adds up to; not-spending items are left out.
  int get spentPaise => items.where((i) => i.kind == InboxKind.spend).fold(0, (sum, i) => sum + i.amountPaise);

  Color colourIn(LoopdColors c) => colour == null ? c.cardBlank : Color(colour!);
}

/// The items grouped by bank, the largest group first. Inside a group, items
/// that need a look come first, then not-spending ones, then ready ones,
/// newest first (mockup S5).
List<BankGroup> groupByBank(List<InboxItem> items) {
  final byCode = <String, List<InboxItem>>{};
  for (final item in items) {
    // Only a pasted message can have no sender.
    final code = bankCodeOfSender(item.senderCode ?? 'Pasted');
    byCode.putIfAbsent(code, () => []).add(item);
  }
  int rank(InboxState state) => switch (state) {
    InboxState.needsLook => 0,
    InboxState.notSpending => 1,
    InboxState.ready => 2,
  };
  final groups = [
    for (final MapEntry(key: code, value: list) in byCode.entries)
      BankGroup(
        code: code,
        name: bankOfCode(code)?.name ?? code,
        colour: bankOfCode(code)?.colour,
        items: list
          ..sort((a, b) {
            final byState = rank(a.state).compareTo(rank(b.state));
            return byState != 0 ? byState : b.occurredAt.compareTo(a.occurredAt);
          }),
      ),
  ];
  groups.sort((a, b) => b.items.length.compareTo(a.items.length));
  return groups;
}

/// The name a row shows: the shop or person, or what happened. Money in that
/// names no sender is from "Unknown" (owner, 30 Nov 2026).
String itemTitle(InboxItem item) => switch (item.kind) {
  InboxKind.atm => 'ATM withdrawal',
  InboxKind.moneyIn => 'From ${item.payee ?? 'Unknown'}',
  InboxKind.cardPayment => 'Card bill paid',
  InboxKind.spend => item.payee ?? 'Payment',
};

/// Where an item's details came from, as its card says.
String foundIn(InboxItem item) => item.isPasted
    ? 'From your message'
    : item.isEmail
    ? 'Detected from email'
    : 'Detected from SMS';

/// "14 Nov", as rows show the day.
String shortDay(DateTime at) => '${at.day} ${_months[at.month - 1]}';

/// "14 Nov, 10:39 am".
String shortDayTime(DateTime at) {
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '${shortDay(at)}, $hour:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'am' : 'pm'}';
}

/// What a pair is (mockup S7); a question when only the amount matches.
String pairTitle(InboxPair pair) => switch ((pair.kind, pair.isSure)) {
  (PairKind.cardBill, true) => 'Card bill paid',
  (PairKind.cardBill, false) => 'Card bill?',
  (PairKind.transfer, true) => 'Self transfer',
  (PairKind.transfer, false) => 'Self transfer?',
};

/// The heading over self transfers; card bills sit with them.
String pairsTitle(List<InboxPair> pairs) {
  final bills = pairs.where((pair) => pair.kind == PairKind.cardBill).length;
  if (bills == 0) return 'Self transfer';
  return bills == pairs.length ? 'Card bill' : 'Self transfer and card bill';
}

/// Why Loopd thinks so, in a few words.
String pairWhy(InboxPair pair) {
  switch (pair.evidence) {
    case PairEvidence.sameReference:
      return 'Same reference number';
    case PairEvidence.bothSides:
      return 'Bank and card messages match';
    case PairEvidence.bankSays:
      return 'The SMS doesn’t say which card';
    case PairEvidence.yourName:
      // With one message, the route already says how much of the name matches.
      return pair.into == null ? 'Is this you?' : 'Your name and the amount match';
    case PairEvidence.sameAmount:
      final into = pair.into!;
      DateTime day(InboxItem item) => DateTime.utc(item.receivedAt.year, item.receivedAt.month, item.receivedAt.day);
      final days = day(pair.out).difference(day(into)).inDays.abs();
      return 'Same amount, ${switch (days) {
        0 => 'same day',
        1 => '1 day apart',
        _ => '$days days apart',
      }}';
  }
}

/// What the owner needs to know before they answer.
String pairNote(InboxPair pair) => switch ((pair.evidence, pair.kind)) {
  (PairEvidence.yourName, _) =>
    'The name in the SMS matches ${pair.nameMatch == NameMatch.full ? 'yours' : 'part of yours'}. Someone else can '
        'have the same name, so please check.',
  (PairEvidence.sameAmount, PairKind.cardBill) => 'The amount matches. Is this a card bill, or a payment?',
  (PairEvidence.sameAmount, PairKind.transfer) =>
    'Both accounts are yours and the amount matches. Is this a self transfer, or a payment?',
  (_, PairKind.cardBill) => 'A card bill is not spending. The purchases were counted when you made them.',
  (_, PairKind.transfer) => 'Both accounts are yours, so this is not spending.',
};

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "November", for the import's first choice (owner, 29 Nov 2026: the
/// month's name, not "This month").
const monthFullNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The line under a row's name (mockup S5): when, the category and the
/// account for a ready one; why for one that needs a look; what kind for one
/// that is not spending.
String itemLine(InboxItem item, {LedgerAccount? account, String? categoryName}) {
  final reasons = item.reasons;
  if (item.state == InboxState.needsLook) {
    return lookQuestion(item, reasons.first);
  }
  final where = account == null ? null : '${account.nickname}${account.last4 == null ? '' : ' ••${account.last4}'}';
  if (item.state == InboxState.notSpending) {
    // A card bill says no more: its title says it was paid (owner, 13 Dec
    // 2026).
    final what = switch (item.kind) {
      InboxKind.atm => 'cash taken out, not spending',
      InboxKind.moneyIn => 'money in, not spending',
      InboxKind.cardPayment => 'card bill',
      InboxKind.spend => 'payment, not spending',
    };
    return [?where, what].join(' · ');
  }
  return [shortDay(item.occurredAt), categoryName ?? 'Misc', ?account?.nickname].join(' · ');
}

/// "16 payments · ₹14,567".
String groupLine(BankGroup group) {
  final n = group.items.length;
  return '$n ${n == 1 ? 'payment' : 'payments'} · ${formatRupees(group.spentPaise)}';
}

/// One shop paid more than once, in the By shop view (mockup S6; owner,
/// 29 Nov 2026): its ready payments, to save in one category with one pick.
class ShopGroup {
  ShopGroup({required this.name, required this.items, required this.lookCount, required this.bankNames});

  /// As the first message wrote it, such as "SATHYA D".
  final String name;

  /// Its payments with a green tick, newest first.
  final List<InboxItem> items;

  /// Its payments that still need a look; they are not saved with the rest.
  final int lookCount;
  final List<String> bankNames;

  int get totalPaise => items.fold(0, (sum, item) => sum + item.amountPaise);

  /// The category they share, or null when it differs or is not set.
  String? get sharedCategoryId {
    final first = items.first.categoryId;
    return items.every((item) => item.categoryId == first) ? first : null;
  }

  /// "4 payments · 1–15 Nov".
  String get line {
    final days = items.map((item) => item.occurredAt).toList()..sort();
    final first = shortDay(days.first);
    final last = shortDay(days.last);
    final span = first == last
        ? first
        : (days.first.month == days.last.month ? '${days.first.day}–$last' : '$first – $last');
    return '${items.length} payments · $span';
  }
}

/// The shops paid more than once among the ready items, the most often paid
/// first. Shops are matched by name, ignoring case and spaces.
List<ShopGroup> groupByShop(List<InboxItem> items) {
  String? key(InboxItem item) => item.payee?.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  final ready = <String, List<InboxItem>>{};
  final looks = <String, int>{};
  for (final item in items) {
    final k = key(item);
    if (k == null || k.isEmpty || item.kind != InboxKind.spend) continue;
    if (item.state == InboxState.ready) {
      ready.putIfAbsent(k, () => []).add(item);
    } else if (item.state == InboxState.needsLook) {
      looks[k] = (looks[k] ?? 0) + 1;
    }
  }
  final groups = [
    for (final MapEntry(key: k, value: list) in ready.entries)
      if (list.length >= 2)
        ShopGroup(
          name: list.first.payee!,
          items: list..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
          lookCount: looks[k] ?? 0,
          bankNames: {
            for (final item in list)
              bankOfCode(bankCodeOfSender(item.senderCode ?? ''))?.name ?? item.senderCode ?? 'Pasted',
          }.toList(),
        ),
  ];
  groups.sort((a, b) => b.items.length.compareTo(a.items.length));
  return groups;
}
