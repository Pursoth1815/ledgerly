import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/design_system/components/loopd_card_stack.dart';

import '../support/find_toast.dart';
import '../support/pump_loopd_app.dart';
import '../support/review_deck.dart';

/// Today in the whole app, where its cards watch the ledger and the inbox at
/// once. A card tested alone missed the 30 Nov 2026 bug. Made-up messages.
void main() {
  testWidgets("Today's card opens the Review Inbox, and goes once it is dealt with there", (tester) async {
    final database = await pumpLoopdApp(tester);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.bank, name: 'Federal', bankCode: 'FEDBNK', last4: '2210');
    final now = DateTime.now();
    await CaptureInboxEngine(database, ledger).ingest([
      IncomingSms(
        address: 'AD-FEDBNK-S',
        body: 'Rs 150.00 credited to your A/c XX2210. Ref No 633400000001',
        receivedAt: now,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Waiting for confirmation'), findsOneWidget);
    expect(find.text('Dismiss'), findsNothing, reason: 'no buttons on Today (29f)');
    await tester.ensureVisible(find.byType(LoopdCardStack));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LoopdCardStack));
    await tester.pumpAndSettle();
    expect(find.text('Review Inbox'), findsOneWidget);
    // Money in may be lending, so it has answers and no slide.
    await tester.slideLeft();
    await tester.tap(find.text('Not lending'));
    await tester.pumpAndSettle();
    expect(findToast('Dismissed · not spending'), findsOneWidget);
    // The toast is over the Back button.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Review Inbox'), findsNothing);
    expect(find.text('Waiting for confirmation'), findsNothing);
  });
}
