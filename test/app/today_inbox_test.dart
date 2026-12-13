import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';

import '../support/find_toast.dart';
import '../support/pump_loopd_app.dart';

/// Today in the whole app, where its cards watch the ledger and the inbox at
/// once. A card tested alone missed the 30 Nov 2026 bug. Made-up messages.
void main() {
  testWidgets('a card dismissed on Today goes away at once', (tester) async {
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
    await tester.ensureVisible(find.text('Dismiss'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(findToast('Dismissed · not spending'), findsOneWidget);
    expect(find.text('Waiting for confirmation'), findsNothing);
  });
}
