import 'package:command_parser/command_parser.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../../core/ledger/ledger_engine.dart';
import '../../../../core/ledger/ledger_types.dart';

part 'capture_providers.g.dart';

/// What the capture line is matched against (proposal section 10): the
/// owner's bank accounts and cards, categories, people in Lending and shops
/// named before. Read once when the sheet opens; the sheet is short-lived.
@riverpod
Future<CommandWords> commandWords(Ref ref) async {
  final ledger = ref.watch(ledgerEngineProvider);
  final banks = await ledger.accounts(AccountKind.bank);
  final cards = await ledger.accounts(AccountKind.creditCard);
  final categories = await ledger.categories();
  final lending = await ledger.lending();
  final shops = await ref.watch(captureInboxEngineProvider).shopCategories();
  KnownAccount known(LedgerAccount account, AccountType type) => KnownAccount(
    id: account.id,
    type: type,
    nickname: account.nickname,
    bankName: account.bankName,
    digits: account.last4,
    isDefault: account.isDefault,
  );
  return CommandWords(
    accounts: [
      for (final bank in banks) known(bank, AccountType.bank),
      for (final card in cards) known(card, AccountType.card),
    ],
    categories: [for (final category in categories) KnownCategory(id: category.id, name: category.name)],
    people: [
      for (final person in lending.people) KnownPerson(id: person.id, name: person.name, owedPaise: person.owedPaise),
    ],
    shops: shops,
  );
}
