import '../ledger/account_digits.dart';
import '../ledger/banks.dart';
import '../ledger/ledger_types.dart';
import 'payment_matches.dart';
import 'planner_types.dart';

/// Which card or bank account pays what is in the Agenda (mockup 47). Pure
/// rules: nothing here is saved, and nothing is guessed.
class PaidFromRules {
  /// [accounts] are the saved bank accounts and cards, [funding] the account
  /// each linked expense was paid from, and [spending] the newest first.
  PaidFromRules({
    required List<LedgerAccount> accounts,
    required this.tasks,
    required this.funding,
    required Iterable<SpendingEntry> spending,
  }) : _accounts = {for (final account in accounts) account.id: account} {
    for (final entry in spending) {
      if (entry.shopKey case final key?) _lastAtShop.putIfAbsent(key, () => entry);
    }
  }

  final List<Task> tasks;
  final Map<String, String> funding;
  final Map<String, LedgerAccount> _accounts;
  final Map<String, SpendingEntry> _lastAtShop = {};

  /// The last purchase at the shop of [title] or [shopKey].
  SpendingEntry? lastAt(String title, String? shopKey) =>
      _lastAtShop[shopKey] ??
      _lastAtShop.entries.where((shop) => sameShop(title, shop.key)).map((shop) => shop.value).firstOrNull;

  /// The card the bank named, with the owner's own name for it once it is
  /// saved. Null when the message did not say.
  PaidFrom? ofDebit(BankDebit debit) {
    final code = debit.cardCode;
    if (code == null) return null;
    final bank = bankOfCode(code);
    final cards = [
      for (final account in _accounts.values)
        if (account.kind == AccountKind.creditCard &&
            account.bankCode != null &&
            bankCodeOfSender(account.bankCode!) == bankCodeOfSender(code))
          account,
    ];
    final digits = debit.cardLast4;
    final matches = digits == null
        ? cards
        : [
            for (final card in cards)
              if (card.last4 case final saved? when sameEnding(saved, digits)) card,
          ];
    if (matches.length == 1) return _named(matches.single);
    final name = bank?.name.replaceFirst(RegExp(r' Bank$'), '');
    return (name: name == null ? 'Credit card' : '$name card', last4: digits, isCard: true);
  }

  /// What pays [payment]: the card the bank named, or else what paid it last.
  PaidFrom? ofPayment(Task payment) {
    if (payment.bank case final debit?) {
      if (ofDebit(debit) case final named?) return named;
    }
    if (payment.isDone) return _account(funding[payment.expenseId]);
    final earlier = [
      for (final task in tasks)
        if (task.repeatOf == payment.id && funding.containsKey(task.expenseId)) task,
    ]..sort((a, b) => b.due.compareTo(a.due));
    return _account(
      earlier.isEmpty ? lastAt(payment.title, payment.shopKey)?.accountId : funding[earlier.first.expenseId],
    );
  }

  /// Null for cash, and for a removed account.
  PaidFrom? _account(String? id) => switch (_accounts[id]) {
    final account? => _named(account),
    null => null,
  };

  static PaidFrom _named(LedgerAccount account) =>
      (name: account.nickname, last4: account.last4, isCard: account.kind == AccountKind.creditCard);
}
