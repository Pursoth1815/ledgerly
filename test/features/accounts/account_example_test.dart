import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/account_example.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/sms_scanner.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/accounts/presentation/account_example_box.dart';
import 'package:loopd/features/accounts/presentation/add_account_sheet.dart';

import '../../support/fake_sms_api.dart';

/// Answers each look when the test says so.
class FakeScanner extends SmsScanner {
  FakeScanner(AppDatabase db, LedgerEngine ledger)
    : super(FakeSmsApi(), CaptureInboxEngine(db, ledger), SmsCaptureSettingStore(db));

  final looks = <(String, String)>[];
  final answers = <String, FutureOr<AccountExample>>{};

  @override
  Future<AccountExample> findExample({required String bankCode, required String digits, bool Function()? stop}) async {
    looks.add((bankCode, digits));
    return await answers[digits] ?? const AccountExample(ExampleStatus.none);
  }
}

/// A bank account with three digits, and its example SMS (screens A13 and
/// A14). Made-up messages and digits.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const credit = 'ICICI Bank Account XX864 credited:Rs. 520.00 on 01-Nov-26. Info INF*INFT*01.';
  final found = AccountExample(
    ExampleStatus.matches,
    digits: '864',
    shown: 'Account XX864',
    receivedAt: DateTime(2026, 11, 28),
  );
  late LedgerEngine ledger;
  late FakeScanner scanner;
  late int clipboardReads;
  String? copied;

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Joint',
      bankName: 'ICICI Bank',
      bankCode: 'ICICIT',
      last4: '7742',
    );
    scanner = FakeScanner(database, ledger);
    clipboardReads = 0;
    copied = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      clipboardReads++;
      return copied == null ? null : {'text': copied};
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = textScale == 1 ? 2.75 : 3.375;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database), smsScannerProvider.overrideWithValue(scanner)],
        child: MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()),
      ),
    );
    unawaited(showAddAccountSheet(tester.element(find.byType(Scaffold)), kind: AccountKind.bank));
    await tester.pumpAndSettle();
  }

  Future<void> pickIcici(WidgetTester tester) async {
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'icici');
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICICI Bank').last);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits, {bool wait = true}) async {
    await tester.enterText(find.byKey(AddAccountSheet.last4FieldKey), digits);
    await tester.pumpAndSettle();
    if (!wait) return;
    await tester.pump(AccountExampleBox.pause);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label == label));

  testWidgets('three digits are saved as they are, with an example found by Loopd', (tester) async {
    await pump(tester);
    scanner.answers['864'] = found;
    await pickIcici(tester);
    expect(find.text('If your bank’s SMS shows only 3, enter those.'), findsOneWidget);
    await type(tester, '86');
    expect(button(tester, 'Add account').onTap, isNull);
    expect(scanner.looks, isEmpty);

    await type(tester, '864', wait: false);
    expect(find.text('Looking for an example SMS…'), findsOneWidget);
    expect(button(tester, 'Add account').onTap, isNotNull, reason: 'the example is optional');
    await tester.pump(AccountExampleBox.pause);
    await tester.pumpAndSettle();
    expect(scanner.looks, [('ICICIT', '864')]);
    expect(find.text('Example found in your SMS'), findsOneWidget);
    expect(find.text('Account XX864 · 28 Nov'), findsOneWidget);
    expect(find.text('•••• 864'), findsOneWidget, reason: 'the preview adds no 0');
    expect(clipboardReads, 0);

    await tap(tester, 'Add account');
    final saved = (await tester.runAsync(() => ledger.accounts(AccountKind.bank)))!;
    expect(saved.map((a) => a.last4), ['7742', '864']);
  });

  testWidgets('only for three digits of a listed bank’s account', (tester) async {
    await pump(tester);
    await type(tester, '864');
    expect(find.byType(AccountExampleBox), findsNothing, reason: 'no bank yet');
    await type(tester, '');
    await pickIcici(tester);
    await type(tester, '4864');
    expect(find.byType(AccountExampleBox), findsNothing, reason: 'four digits');
    await type(tester, '742');
    expect(find.byType(AccountExampleBox), findsNothing, reason: 'the same ending as Joint');
    expect(
      find.text('Joint at this bank already ends ••7742. Enter all 4 digits so Loopd can tell them apart.'),
      findsOneWidget,
    );
    expect(button(tester, 'Add account').onTap, isNull);
    expect(scanner.looks, isEmpty);

    await type(tester, '864');
    expect(find.byType(AccountExampleBox), findsOneWidget);
    await tap(tester, 'Credit card');
    expect(find.byType(AccountExampleBox), findsNothing);
    expect(find.text('Last four digits'), findsOneWidget);
    expect(button(tester, 'Add card').onTap, isNull, reason: 'a card needs four');

    await tap(tester, 'Bank account');
    await tester.enterText(find.byKey(AddAccountSheet.bankFieldKey), 'Lake Bank');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add “Lake Bank” as a new bank'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountExampleBox), findsNothing, reason: 'its SMS are not linked');
    expect(button(tester, 'Add account').onTap, isNotNull);
  });

  testWidgets('a fourth digit typed at once starts no look, and an old answer is never shown', (tester) async {
    await pump(tester);
    await pickIcici(tester);
    await type(tester, '864', wait: false);
    await type(tester, '4864');
    expect(scanner.looks, isEmpty);

    final slow = Completer<AccountExample>();
    scanner.answers['864'] = slow.future;
    await type(tester, '864');
    await type(tester, '927');
    slow.complete(found);
    await tester.pumpAndSettle();
    expect(scanner.looks, [('ICICIT', '864'), ('ICICIT', '927')]);
    expect(find.text('Example found in your SMS'), findsNothing);
    expect(find.text('Have an example SMS? (optional)'), findsOneWidget);
  });

  testWidgets('a pasted example: other digits, Use, and then it matches', (tester) async {
    await pump(tester);
    await pickIcici(tester);
    await type(tester, '864');
    expect(clipboardReads, 0, reason: 'read only when Paste is tapped');
    await tap(tester, 'Paste');
    expect(find.text('Nothing to paste. Copy a message first.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    copied = 'hello';
    await tap(tester, 'Paste');
    expect(find.text('Loopd can’t check this SMS'), findsOneWidget);

    copied = credit.replaceFirst('XX864', 'XX927');
    await tap(tester, 'Paste another');
    expect(find.text('This SMS has different digits'), findsOneWidget);
    expect(find.text('Account XX927'), findsOneWidget);
    expect(find.text('•••• 864'), findsOneWidget, reason: 'nothing changes by itself');
    expect(button(tester, 'Add account').onTap, isNotNull, reason: 'it never stops Add');

    await tap(tester, 'Use 927');
    expect(find.text('•••• 927'), findsOneWidget);
    expect(find.text('This SMS matches'), findsOneWidget);
    expect(scanner.looks, [('ICICIT', '864')]);
    expect(await tester.runAsync(() => ledger.accounts(AccountKind.bank)), hasLength(1));
  });

  testWidgets('an example that shows all four offers them', (tester) async {
    await pump(tester);
    scanner.answers['864'] = AccountExample(
      ExampleStatus.allFour,
      digits: '4864',
      shown: 'Account XX4864',
      receivedAt: DateTime(2026, 11, 28),
    );
    await pickIcici(tester);
    await type(tester, '864');
    expect(find.text('Your SMS shows all 4 digits'), findsOneWidget);
    await tap(tester, 'Use 4864');
    expect(find.text('•••• 4864'), findsOneWidget);
    expect(find.byType(AccountExampleBox), findsNothing);
  });

  testWidgets('with detection off, or when the phone cannot be read, it offers Paste', (tester) async {
    await pump(tester);
    scanner.answers['864'] = const AccountExample(ExampleStatus.notLooked);
    await pickIcici(tester);
    await type(tester, '864');
    expect(find.textContaining('SMS detection is off, so Loopd didn’t look.'), findsOneWidget);
    expect(button(tester, 'Paste').onTap, isNotNull);

    scanner.answers['927'] = Future<AccountExample>.error(PlatformException(code: 'sms'))..ignore();
    await type(tester, '927');
    expect(find.textContaining('Loopd found no ICICI Bank SMS ending in 927.'), findsOneWidget);
  });

  testWidgets('fits a small screen with larger text', (tester) async {
    await pump(tester, textScale: 1.5);
    // The card preview is already too wide here as the sheet opens, which is
    // older than the example. Everything after this must fit.
    tester.takeException();
    await pickIcici(tester);
    await type(tester, '864');
    copied = credit.replaceFirst('XX864', 'XX3927');
    await tap(tester, 'Paste');
    await tester.ensureVisible(find.text('Add account'));
    await tester.pumpAndSettle();
    expect(find.text('Use 3927'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
