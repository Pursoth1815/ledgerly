import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/review/review.dart';

/// The one-time note about the lock screen (N6; owner, 30 Nov 2026).
void main() {
  for (final brightness in Brightness.values) {
    testWidgets('it fits a small phone with large text, ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(theme: loopdTheme(brightness), home: const Scaffold()));
      final answer = showLockScreenSheet(tester.element(find.byType(Scaffold)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Not now').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
    });
  }

  testWidgets('closing it any other way is Not now', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: loopdTheme(Brightness.dark), home: const Scaffold()));
    final answer = showLockScreenSheet(tester.element(find.byType(Scaffold)));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(await answer, isFalse);
  });
}
