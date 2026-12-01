import 'ledger_types.dart';

/// The last digits of accounts and cards, which link each SMS. A bank
/// account has its last three or four, because some banks' SMS show only
/// three; a card always has four (owner, 1 Dec 2026).
bool digitsComplete(AccountKind kind, String digits) =>
    RegExp(kind == AccountKind.bank ? r'^\d{3,4}$' : r'^\d{4}$').hasMatch(digits);

/// Whether [a] and [b] can be the end of one number: the same digits, as far
/// as the shorter one goes.
bool sameEnding(String a, String b) => a.length < b.length ? b.endsWith(a) : a.endsWith(b);

/// The one of [saved] that keeps [digits] from being saved, if any. All of
/// [saved] must be of the same kind.
///
/// The same digits cannot be saved twice, whatever the bank (owner,
/// 18 Nov 2026). At one bank, 742 and 7742 cannot both be saved either: an
/// SMS that shows 742 could be about both (owner, 1 Dec 2026).
LedgerAccount? digitsTakenBy(
  Iterable<LedgerAccount> saved,
  String digits, {
  required String? bankCode,
  required String? bankName,
}) {
  bool sameBank(LedgerAccount account) {
    if (bankCode != null || account.bankCode != null) return bankCode == account.bankCode;
    final name = bankName?.trim().toLowerCase();
    return name != null && name == account.bankName?.trim().toLowerCase();
  }

  LedgerAccount? alike;
  for (final account in saved) {
    final other = account.last4;
    if (other == null) continue;
    if (other == digits) return account;
    if (other.length != digits.length && sameEnding(other, digits) && sameBank(account)) alike ??= account;
  }
  return alike;
}
