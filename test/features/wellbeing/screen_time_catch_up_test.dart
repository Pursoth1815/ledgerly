import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/wellbeing/usage_days_dao.dart';

import '../../support/fake_usage_platform.dart';
import '../../support/pump_loopd_app.dart';

/// Loopd saves Screen time's finished days each time it opens, and keeps the
/// daily job set while usage access is on (Phase 9, part 2).
void main() {
  Future<int> saved(AppDatabase database) async => (await UsageDaysDao(database).daysFrom('')).length;

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('opening Loopd saves the finished days and sets the daily job', (tester) async {
    final usage = FakeUsagePlatform();
    final database = await pumpLoopdApp(tester, usage: usage);
    expect(await saved(database), greaterThanOrEqualTo(13));
    expect(usage.dailySave, isTrue);
  });

  testWidgets('turning usage access on later is noticed on return', (tester) async {
    final usage = FakeUsagePlatform(access: false);
    final database = await pumpLoopdApp(tester, usage: usage);
    expect(await saved(database), 0);
    expect(usage.dailySave, isFalse);

    usage.access = true;
    await comeBack(tester);
    expect(await saved(database), greaterThanOrEqualTo(13));
    expect(usage.dailySave, isTrue);
  });

  testWidgets('nothing happens on iOS', (tester) async {
    final usage = FakeUsagePlatform(available: false);
    final database = await pumpLoopdApp(tester, usage: usage);
    expect(await saved(database), 0);
    expect(usage.dailySave, isNull);
    expect(usage.reads, 0);
  });
}
