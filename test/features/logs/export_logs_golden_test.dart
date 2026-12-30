@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/logging/log_store.dart';
import 'package:loopd/design_system/loopd_theme.dart';
import 'package:loopd/features/logs/logs.dart';

import '../../support/golden_fonts.dart';
import 'log_seed.dart';

/// Visual tests for Export logs (10h), in both themes (Mac only).
void main() {
  setUpAll(loadGoldenFonts);

  for (final brightness in Brightness.values) {
    testWidgets('Export logs, ${brightness.name}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [logStoreProvider.overrideWithValue(seededLogs())],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: loopdTheme(brightness),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(onPressed: () => showExportLogsSheet(context), child: const Text('Open')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/export_logs_${brightness.name}.png'));
    });
  }
}
