import 'dart:math';

import 'package:command_parser/command_parser.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../../core/card_bills/card_bills.dart';
import '../../../../core/ledger/ledger_engine.dart';
import '../../../../core/ledger/ledger_types.dart';
import '../../../../core/planner/notes_engine.dart';
import '../../../../core/planner/paid_expenses.dart';
import '../../../../core/planner/tasks_engine.dart';
import '../../../../core/travel/travel_engine.dart';
import '../../../wellbeing/wellbeing.dart';
import '../../domain/capture_answer.dart';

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

/// The time the capture line reads against; fixed in tests.
@Riverpod(keepAlive: true)
DateTime Function() captureClock(Ref ref) => DateTime.now;

/// Picks for Decide for me, each choice as likely as the others; fixed in
/// tests.
@Riverpod(keepAlive: true)
Random decideRandom(Ref ref) => Random();

/// The answer to a question typed on the capture line (Phase 10, part 2),
/// worked out from the owner's data when asked; nothing is saved.
@riverpod
Future<CaptureAnswer> captureAnswer(Ref ref, Question question) async {
  final now = ref.watch(captureClockProvider)();
  final ledger = ref.watch(ledgerEngineProvider);
  final tasks = ref.watch(tasksEngineProvider);
  final travel = ref.watch(travelEngineProvider);
  return switch (question) {
    OwedQuestion() => CaptureAnswer.owed(await ledger.lending(), question, now: now),
    NextTripQuestion() => CaptureAnswer.nextTrip(await travel.trips(), now: now),
    SpendQuestion(:final from, :final to) => CaptureAnswer.spend(
      await ledger.spending(from, to),
      question,
      await ref.watch(commandWordsProvider.future),
    ),
    TasksTodayQuestion() => CaptureAnswer.tasksToday(await tasks.tasks(), now: now),
    ScreenTimeQuestion() => CaptureAnswer.screenTime(await ref.watch(screenTimeDataProvider.future)),
    SummaryQuestion(summary: Summary.weekAhead) => CaptureAnswer.weekAhead(
      tasks: await ref.watch(paidExpensesProvider).agenda(),
      trips: await travel.trips(),
      bills: await ref.watch(cardBillsProvider).nextBills(),
      now: now,
    ),
    SummaryQuestion(summary: Summary.monthSoFar) => CaptureAnswer.monthSoFar(
      await ledger.spending(DateTime(now.year, now.month), DateTime(now.year, now.month, now.day + 1)),
      await ref.watch(commandWordsProvider.future),
      now: now,
    ),
    SummaryQuestion(summary: Summary.toReview) => CaptureAnswer.toReview(
      await ref.watch(captureInboxEngineProvider).watchView().first,
      now: now,
    ),
    SummaryQuestion(summary: Summary.notes) => CaptureAnswer.notes(
      await ref.watch(notesEngineProvider).notes(),
      now: now,
    ),
    SummaryQuestion(summary: Summary.lendingByPerson) => CaptureAnswer.lendingByPerson(
      await ledger.lending(),
      now: now,
    ),
  };
}
