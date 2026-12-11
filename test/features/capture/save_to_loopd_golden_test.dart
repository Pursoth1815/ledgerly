@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/capture/capture.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for Save to Loopd (mockup 8c), in both themes (Mac only),
/// with the mockup's made-up text and payment.
void main() {
  setUpAll(loadGoldenFonts);

  const list = 'Hall light fix\nBuy 2 bulbs, wire and tape\nAsk the shop about a 6 A switch';
  const payment =
      'INR 175.00 spent on YES BANK Card X4417 @UPI_CHAI KINGS 14-11-2026 10:39:21 am. Avl Lmt INR 1,23,456.00';

  for (final brightness in Brightness.values) {
    for (final (name, text, found, selected) in [
      ('text', list, null, false),
      ('payment', payment, 'Payment found · ₹175 at CHAI KINGS', false),
      ('selected', list, null, true),
    ]) {
      testWidgets('Save to Loopd, $name, ${brightness.name}', (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: loopdTheme(brightness),
            home: Builder(
              builder: (context) => Scaffold(
                backgroundColor: context.colors.background,
                body: Center(
                  child: FilledButton(
                    onPressed: () => showSaveToLoopdSheet(context, text: text, found: found, selected: selected),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/save_to_loopd_${name}_${brightness.name}.png'),
        );
      });
    }
  }
}
