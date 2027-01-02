import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/logging/log_store.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/logs/logs.dart';

import '../../support/fake_share_api.dart';
import '../../support/find_toast.dart';
import '../../support/pump_loopd_app.dart';
import 'log_seed.dart';

/// Android's share sheet: what it was given.
class _ShareSheet extends FakeShareApi {
  bool fails = false;
  final files = <(String, String)>[];

  @override
  Future<void> shareTextFile(String name, String text) async {
    if (fails) throw PlatformException(code: 'share');
    files.add((name, text));
  }
}

/// Export logs (Phase 14, part 4, mockup 10h), from More.
void main() {
  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<_ShareSheet> open(WidgetTester tester, {LogStore? logs}) async {
    final sheet = _ShareSheet();
    await pumpLoopdApp(tester, logs: logs ?? seededLogs(), share: sheet);
    await press(tester, find.bySemanticsLabel('More'));
    await tester.scrollUntilVisible(find.text('Export logs'), 200);
    await press(tester, find.text('Export logs'));
    expect(find.byType(ExportLogsSheet), findsOneWidget);
    return sheet;
  }

  LoopdButton button(WidgetTester tester) => tester.widget<LoopdButton>(find.byKey(ExportLogsSheet.shareKey));

  testWidgets('shares the days and parts chosen, as plain text', (tester) async {
    final sheet = await open(tester);
    // 7 days at first: each part and its lines.
    for (final label in [
      'Errors, 1 line',
      'SMS and bank emails, 2 lines',
      'Reminders, 1 line',
      'Backup, 1 line',
      'App, 0 lines',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(find.text('21:30 REMIND posted kind=ticket'), findsOneWidget);
    expect(button(tester).label, 'Share logs · 1 KB');

    await press(tester, find.text('30 days'));
    expect(find.bySemanticsLabel('App, 1 line'), findsOneWidget);
    await press(tester, find.descendant(of: find.byType(ExportLogsSheet), matching: find.text('Today')));
    await press(tester, find.text('Reminders'));
    await press(tester, find.byKey(ExportLogsSheet.shareKey));
    await press(tester, find.text('7 days'));
    await press(tester, find.byKey(ExportLogsSheet.shareKey));

    final [(name, text), (_, week)] = sheet.files;
    expect(name, matches(RegExp(r'^loopd-logs-\d{4}-\d\d-\d\d\.txt$')));
    // Errors come first, and it says so when there are none.
    expect(
      week,
      startsWith(
        'ERRORS: 1\n2026-12-28 08:00:00 ERROR  errors uncaught | StateError | package:loopd/app/app.dart:1:2\n\n'
        '2026-12-29 02:00:10 BACKUP backup backup_done\n',
      ),
    );
    expect(text, 'ERRORS: none\n\n2026-12-30 09:15:00 SMS    capture_inbox ingested read=2 added=1 matched=1\n');
  });

  testWidgets('says so when the phone cannot share it', (tester) async {
    final sheet = await open(tester);
    sheet.fails = true;
    await press(tester, find.byKey(ExportLogsSheet.shareKey));
    expect(findToast('The logs couldn’t be shared. Try again.'), findsOneWidget);
    expect(find.byType(ExportLogsSheet), findsOneWidget);
  });

  testWidgets('with nothing logged there is nothing to export', (tester) async {
    await open(tester, logs: LogStore(seededLogs().folder, clock: () => DateTime(2027, 6)));
    expect(find.text('Nothing was logged in this time.'), findsOneWidget);
    expect(button(tester).onTap, isNull);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [logStoreProvider.overrideWithValue(seededLogs())],
        child: MaterialApp(
          theme: loopdTheme(Brightness.dark),
          home: const Scaffold(body: ExportLogsSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(ExportLogsSheet.shareKey).hitTestable(), findsOneWidget);
  });
}
