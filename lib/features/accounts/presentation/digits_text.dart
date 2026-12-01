import '../../../core/ledger/ledger_types.dart';

/// The label of the digits field. Some banks' SMS show only three digits of
/// an account (owner, 1 Dec 2026); a card always has four.
String digitsLabel(AccountKind kind) => kind == AccountKind.bank ? 'Last 3 or 4 digits' : 'Last four digits';

/// Why [digits] cannot be saved. [owner] already has them, or the same
/// ending at the same bank; null when the ledger found it while saving.
String digitsTakenMessage(AccountKind kind, String digits, LedgerAccount? owner) {
  final isCard = kind == AccountKind.creditCard;
  final saved = owner?.last4;
  if (owner == null || saved == null) {
    return 'A ${isCard ? 'card' : 'bank account'} ending ••$digits is already saved.';
  }
  final name = owner.nickname;
  if (saved.length > digits.length) {
    return '$name at this bank already ends ••$saved. Enter all 4 digits so Loopd can tell them apart.';
  }
  if (saved.length < digits.length) {
    return '$name at this bank is saved as ••$saved, so this may be the same account. '
        'If it isn’t, add $name’s fourth digit first.';
  }
  return '$name already ends ••$saved. '
      '${isCard ? 'Each card needs its own last four digits.' : 'Each bank account needs its own digits.'}';
}
