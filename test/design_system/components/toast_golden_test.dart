@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/components/loopd_toast.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_spacing.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/design_system/loopd_typography.dart';

import '../../support/find_toast.dart';
import '../../support/golden_fonts.dart';

/// The frosted toast (round 40, T1) over a page, in both themes: a delete
/// with Undo in dark, a save in light. Run on the Mac with
/// `flutter test --tags golden`, as `components_golden_test.dart` says.
Widget _page(Brightness brightness) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: loopdTheme(brightness),
  home: Builder(
    builder: (context) {
      final c = context.colors;
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(LoopdSpace.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Money', style: LoopdType.display.copyWith(color: c.textPrimary)),
                const SizedBox(height: LoopdSpace.md),
                for (final (name, amount) in [('Food', '₹250'), ('Travel', '₹705'), ('Groceries', '₹1,120')])
                  Padding(
                    padding: const EdgeInsets.only(bottom: LoopdSpace.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(name, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                        ),
                        Text(amount, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  ),
);

void main() {
  setUpAll(loadGoldenFonts);

  final shown = {
    Brightness.dark: ('Deleted ₹250 · Food', LoopdToastKind.deleted, 'Undo'),
    Brightness.light: ('Saved ₹250 · Food', LoopdToastKind.done, null),
  };
  for (final MapEntry(key: brightness, value: (message, kind, action)) in shown.entries) {
    testWidgets('a toast in ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(1080, 1000);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_page(brightness));
      showLoopdToast(
        tester.element(find.byType(Scaffold)),
        message,
        kind: kind,
        action: action,
        onAction: action == null ? null : () {},
      );
      await tester.pumpAndSettle();
      expect(findToast(message), findsOneWidget);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/toast_${brightness.name}.png'));
      // Let it leave, so no timer is left running.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  }
}
