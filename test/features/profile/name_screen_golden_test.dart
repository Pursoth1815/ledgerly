@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/features/profile/presentation/name_form.dart';

import '../../support/golden_fonts.dart';
import '../../support/pump_loopd_app.dart';

/// Visual tests for the name screen (10o), in both themes (Mac only). The
/// rising icons are held still. The name is made up.
void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('The name screen, ${theme.name}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpLoopdApp(tester, theme: theme, name: null);
      await tester.enterText(find.byKey(NameForm.fieldKey), 'Asha Kumar');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/name_${theme.name}.png'));
    });
  }
}
