@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/setup_sheet.dart';
import 'package:loopd/core/platform/platform_api.g.dart' show SmsAccess;
import 'package:loopd/core/settings/setup_setting.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';

import '../support/fake_journey_platform.dart';
import '../support/fake_mail_api.dart';
import '../support/fake_sms_api.dart';
import '../support/golden_fonts.dart';
import '../support/pump_loopd_app.dart';

/// Visual tests for Set up Loopd (31b, 31c), in both themes (Mac only).
void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    for (final reason in SetupReason.values) {
      testWidgets('Set up Loopd, ${reason.name}, ${theme.name}', (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        final fresh = reason == SetupReason.firstOpen;
        await pumpLoopdApp(
          tester,
          theme: theme,
          setup: reason,
          journeys: FakeJourneyPlatform(exact: false)
            ..allowed = !fresh
            ..overOthers = !fresh
            ..unrestricted = false,
          sms: FakeSmsApi()..access = fresh ? SmsAccess.denied : SmsAccess.granted,
          mail: FakeMailApi(),
          seed: (database) => SmsCaptureSettingStore(database).setEnabled(enabled: !fresh),
        );
        await expectLater(
          // Only the sheet: Today behind it shows the real date.
          find.byType(SetupSheet),
          matchesGoldenFile('goldens/setup_${reason.name}_${theme.name}.png'),
        );
      });
    }
  }
}
