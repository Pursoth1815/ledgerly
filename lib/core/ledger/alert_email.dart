import 'ledger_types.dart';

/// [address] trimmed and in lower case, or null when it does not look like
/// an email address: one @, something before it, and a domain with a dot
/// after it (Phase 6, mockup E6). Gmail shows the address in lower case.
String? normaliseAlertEmail(String address) {
  final email = address.trim().toLowerCase();
  final ok = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)*\.[a-z]{2,}$').hasMatch(email);
  return ok ? email : null;
}

/// Each alert email saved on [accounts], first saved first, with the
/// accounts and cards that use it.
Map<String, List<LedgerAccount>> alertEmailUses(Iterable<LedgerAccount> accounts) {
  final uses = <String, List<LedgerAccount>>{};
  for (final account in accounts) {
    final email = account.alertEmail;
    if (email != null) (uses[email] ??= []).add(account);
  }
  return uses;
}
