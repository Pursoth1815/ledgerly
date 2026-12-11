@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/capture/capture.dart';

import '../../support/golden_fonts.dart';

/// Visual tests for Save to Loopd (mockups 8c and V9), in both themes (Mac
/// only), with the mockups' made-up text, payment and files.
void main() {
  setUpAll(loadGoldenFonts);

  const list = 'Hall light fix\nBuy 2 bulbs, wire and tape\nAsk the shop about a 6 A switch';
  const payment =
      'INR 175.00 spent on YES BANK Card X4417 @UPI_CHAI KINGS 14-11-2026 10:39:21 am. Avl Lmt INR 1,23,456.00';

  for (final brightness in Brightness.values) {
    for (final (name, text, found, selected, file) in [
      ('text', list, null, false, null),
      ('payment', payment, 'Payment found · ₹175 at CHAI KINGS', false, null),
      ('selected', list, null, true, null),
      (
        'file_pdf',
        '',
        null,
        false,
        const SharedStoredFile(id: 'f1', isPdf: true, pages: 1, bytes: 210000, name: 'e-ticket-24-dec.pdf'),
      ),
      (
        'file_photo',
        '',
        null,
        false,
        const SharedStoredFile(id: 'f2', isPdf: false, pages: 1, bytes: 2300000, name: 'IMG_20261211_1042.jpg'),
      ),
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
                    onPressed: () => file == null
                        ? showSaveToLoopdSheet(context, text: text, found: found, selected: selected)
                        : showSaveFileToLoopdSheet(context, file: file),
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
