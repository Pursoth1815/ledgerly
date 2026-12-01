import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import 'lending_parts.dart';

/// What [person] owes, as plain text to share. It is for them to read, so it
/// has no bank accounts and none of the owner's notes.
String lendingStatement(LendingPerson person, {required DateTime now}) {
  final lines = [
    for (final entry in person.entries)
      [
        '${lendingDay(entry.occurredAt)}: ',
        switch (entry.kind) {
          TransactionKind.loan => 'lent ${formatRupees(entry.amountPaise)}',
          TransactionKind.repayment => 'paid back ${formatRupees(entry.amountPaise)}',
          _ => 'written off ${formatRupees(entry.amountPaise)}',
        },
        if (entry.about case final about?) ' ($about)',
        '. Still owed: ${formatRupees(entry.owedAfterPaise)}',
      ].join(),
  ];
  return [
    '${person.name}: ${formatRupees(person.owedPaise)} still owed on ${lendingDay(now)}',
    '',
    ...lines,
  ].join('\n');
}
