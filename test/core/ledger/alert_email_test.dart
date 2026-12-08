import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/alert_email.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

/// Made-up addresses only (CLAUDE.md, privacy of test data).
void main() {
  test('An alert email is trimmed and lower-cased, and only an address is kept', () {
    expect(normaliseAlertEmail(' Asha.K@Example.COM '), 'asha.k@example.com');
    expect(normaliseAlertEmail('asha+bank@mail.example.co.in'), 'asha+bank@mail.example.co.in');
    for (final wrong in ['', 'asha', 'asha@', '@example.com', 'asha@example', 'asha@example.c', 'a b@example.com']) {
      expect(normaliseAlertEmail(wrong), isNull, reason: wrong);
    }
  });

  test('Each saved address lists the accounts and cards that use it', () {
    LedgerAccount account(String id, AccountKind kind, String? email) =>
        LedgerAccount(id: id, kind: kind, nickname: id, isDefault: false, alertEmail: email);
    final uses = alertEmailUses([
      account('Primary', AccountKind.bank, 'asha.k@example.com'),
      account('Savings', AccountKind.bank, null),
      account('Salary', AccountKind.bank, 'asha.work@example.com'),
      account('Kiwi', AccountKind.creditCard, 'asha.k@example.com'),
    ]);
    expect(uses.keys, ['asha.k@example.com', 'asha.work@example.com']);
    expect(uses['asha.k@example.com']!.map((a) => a.id), ['Primary', 'Kiwi']);
  });
}
