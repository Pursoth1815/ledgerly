import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/ledger/upi_ids.dart';
import 'package:loopd/core/platform/shared_text.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/accounts/accounts.dart';
import 'package:loopd/features/accounts/presentation/get_paid_sheet.dart';
import 'package:loopd/features/accounts/presentation/pay_card.dart';
import 'package:loopd/features/accounts/presentation/upi_ids_sheet.dart';

import '../../support/fake_share_api.dart';
import '../../support/golden_fonts.dart';

/// Get paid: a bank account's own UPI IDs and their QR (mockup `UpiQr`).
/// Names, digits and IDs are made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadGoldenFonts);

  late UpiIdBook book;
  late FakeShareApi share;
  late String primary;
  late String savings;

  Future<void> pump(
    WidgetTester tester, {
    List<String> ids = const [],
    List<String> savingsIds = const [],
    Brightness brightness = Brightness.dark,
    bool wallet = false,
  }) async {
    final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    addTearDown(database.close);
    final ledger = LedgerEngine(database);
    await ledger.ensureDefaults();
    primary = await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Primary',
      bankName: 'Federal Bank',
      last4: '2210',
      makeDefault: true,
    );
    savings = await ledger.addAccount(kind: AccountKind.bank, name: 'Savings', bankName: 'HDFC Bank', last4: '8124');
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankName: 'YES BANK', last4: '4417');
    book = UpiIdBook(database);
    for (final id in ids) {
      await book.add(primary, id);
    }
    for (final id in savingsIds) {
      await book.add(savings, id);
    }
    share = FakeShareApi();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          bankEmailsAvailableProvider.overrideWithValue(false),
          shareApiProvider.overrideWithValue(share),
          profileNameProvider.overrideWithValue('Asha K'),
        ],
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: loopdTheme(brightness), home: const Scaffold()),
      ),
    );
    final context = tester.element(find.byType(Scaffold));
    unawaited(
      wallet
          ? showAccountsSheet(context, clock: () => DateTime(2026, 11, 17, 9))
          : showGetPaidSheet(context, accountId: primary),
    );
    await tester.pumpAndSettle();
  }

  LoopdButton button(WidgetTester tester, String label) =>
      tester.widget<LoopdButton>(find.byWidgetPredicate((w) => w is LoopdButton && w.label == label));

  Future<void> openIds(WidgetTester tester, String shown) async {
    await tester.tap(find.bySemanticsLabel('$shown, all UPI IDs of this account'));
    await tester.pumpAndSettle();
  }

  /// On its top edge: the next card in the stack covers the rest.
  Future<void> openCard(WidgetTester tester, String name) =>
      tester.tapAt(tester.getTopLeft(find.bySemanticsLabel(RegExp('^$name')).first) + const Offset(60, 12));

  testWidgets('My QR is on an opened bank account, never on a card', (tester) async {
    await pump(tester, wallet: true);
    expect(find.text('My QR'), findsNothing);
    await openCard(tester, 'Kiwi');
    await tester.pumpAndSettle();
    expect(find.text('My QR'), findsNothing, reason: 'nobody pays into a card');
    await tester.tap(find.bySemanticsLabel('Back to all accounts and cards'));
    await tester.pumpAndSettle();
    await openCard(tester, 'Primary');
    await tester.pumpAndSettle();
    await tester.tap(find.text('My QR'));
    await tester.pumpAndSettle();
    expect(find.text('Get paid'), findsOneWidget);
    expect(find.text('Your QR appears here'), findsOneWidget);
  });

  testWidgets('the first ID is typed once, and its QR appears', (tester) async {
    await pump(tester);
    expect(button(tester, 'Save').onTap, isNull);
    await tester.enterText(find.byKey(GetPaidSheet.fieldKey), 'asha.k');
    await tester.pump();
    expect(button(tester, 'Save').onTap, isNull, reason: 'no handle yet');
    await tester.enterText(find.byKey(GetPaidSheet.fieldKey), 'Asha.K@okfed');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('QR code to pay asha.k@okfed'), findsOneWidget);
    expect(find.text('Asha K'), findsWidgets);
    expect(await book.accounts(), {'asha.k@okfed': primary});
  });

  testWidgets('an ID that is already saved is refused, in words', (tester) async {
    await pump(tester, savingsIds: ['asha.k@okhd']);
    await tester.enterText(find.byKey(GetPaidSheet.fieldKey), 'asha.k@okhd');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This UPI ID is already saved.'), findsOneWidget);
    expect(await book.accounts(), {'asha.k@okhd': savings});
  });

  testWidgets('another ID is picked from the sheet, and stays shown', (tester) async {
    await pump(tester, ids: ['asha.k@okfed', 'ashak@upi']);
    await openIds(tester, 'asha.k@okfed');
    expect(find.text('Your UPI IDs'), findsOneWidget);
    expect(find.text('Federal Bank · Primary'), findsOneWidget);
    await tester.tap(find.text('@upi'));
    await tester.pumpAndSettle();
    expect(find.text('Your UPI IDs'), findsNothing);
    expect(find.bySemanticsLabel('QR code to pay ashak@upi'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(GetPaidSheet)));
    expect(container.read(ownUpiIdsProvider).value![primary]!.shown, 'ashak@upi');
  });

  testWidgets('Add UPI ID asks on the card, and Back returns to the QR', (tester) async {
    await pump(tester, ids: ['asha.k@okfed']);
    await openIds(tester, 'asha.k@okfed');
    await tester.tap(find.textContaining('Add UPI ID'));
    await tester.pumpAndSettle();
    expect(find.byKey(GetPaidSheet.fieldKey), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('QR code to pay asha.k@okfed'), findsOneWidget);
  });

  testWidgets('an ID added later leaves the QR on the one picked before', (tester) async {
    await pump(tester, ids: ['asha.k@okfed']);
    await openIds(tester, 'asha.k@okfed');
    await tester.tap(find.textContaining('Add UPI ID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(GetPaidSheet.fieldKey), 'ashak@upi');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('UPI ID added'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('QR code to pay asha.k@okfed'), findsOneWidget);
    expect((await book.accounts()).keys, ['asha.k@okfed', 'ashak@upi']);
  });

  testWidgets('the light passes over a card each time it comes to the front', (tester) async {
    await pump(tester, ids: ['asha.k@okfed'], savingsIds: ['asha.k@okhd']);
    // The light is drawn over the card in front, and only there.
    int lit() => find
        .descendant(
          of: find.byType(PayCardTurn),
          matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_LightPainter'),
        )
        .evaluate()
        .length;
    expect(lit(), 0, reason: 'it has passed');
    for (final way in [-300.0, 300.0, -300.0]) {
      await tester.fling(find.byType(PageView), Offset(way, 0), 1200);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));
      expect(lit(), 1, reason: 'swiped $way');
      await tester.pumpAndSettle();
    }
  });

  testWidgets('sliding an ID left deletes it, and Undo brings it back', (tester) async {
    await pump(tester, ids: ['asha.k@okfed', 'ashak@upi']);
    await openIds(tester, 'asha.k@okfed');
    await tester.drag(find.text('@upi'), const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect((await book.accounts()).keys, ['asha.k@okfed']);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await book.accounts()).keys, ['asha.k@okfed', 'ashak@upi']);
    expect(find.text('@upi'), findsOneWidget);
  });

  testWidgets('the ID cards come in one after another each time', (tester) async {
    await pump(tester, ids: ['asha.k@okfed', 'ashak@upi']);
    double shown(String handle) =>
        tester.widget<Opacity>(find.ancestor(of: find.text(handle), matching: find.byType(Opacity)).last).opacity;
    for (var time = 0; time < 2; time++) {
      await tester.tap(find.bySemanticsLabel('asha.k@okfed, all UPI IDs of this account'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(shown('@okfed'), greaterThan(shown('@upi')), reason: 'opening $time');
      await tester.pumpAndSettle();
      expect(shown('@upi'), 1);
      Navigator.of(tester.element(find.byType(UpiIdsSheet))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a swipe goes to the next bank that has an ID', (tester) async {
    await pump(tester, ids: ['asha.k@okfed'], savingsIds: ['asha.k@okhd']);
    expect(find.bySemanticsLabel('Bank 1 of 2'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Bank 2 of 2'), findsOneWidget);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(find.bySemanticsLabel('Copy UPI ID'));
    await tester.pumpAndSettle();
    expect(copied, 'asha.k@okhd');
  });

  testWidgets('Share sends a picture of the card with the ID as text', (tester) async {
    await pump(tester, ids: ['asha.k@okfed']);
    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 100 && share.pictures.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    final (png, text) = share.pictures.single;
    expect(text, 'asha.k@okfed');
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
    // Width and height, from the PNG's header.
    final header = ByteData.sublistView(png, 16, 24);
    expect(header.getUint32(0), 1080);
    expect(header.getUint32(4), closeTo(1080 * PayCard.height / PayCard.width, 1));
    await tester.pumpAndSettle();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('nothing overflows at text size $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, ids: ['a.very.long.made.up.name.for.asha@okfederalbank']);
      await openIds(tester, 'a.very.long.made.up.name.for.asha@okfederalbank');
      await tester.tap(find.textContaining('Add UPI ID'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('Get paid, ${brightness.name}', tags: 'golden', (tester) async {
      await pump(tester, brightness: brightness);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/get_paid_first_${brightness.name}.png'));
      await tester.enterText(find.byKey(GetPaidSheet.fieldKey), 'asha.k@okfed');
      await book.add(savings, 'asha.k@okhd');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/get_paid_${brightness.name}.png'));
      await book.add(primary, 'ashak@upi');
      await book.add(primary, '9000000000@okaxis');
      await tester.pumpAndSettle();
      await openIds(tester, 'asha.k@okfed');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/upi_ids_${brightness.name}.png'));
    });
  }
}
