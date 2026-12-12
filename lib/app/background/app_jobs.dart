import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/background/background_job.dart';
import '../../core/background/self_test_job.dart';
import '../../core/backup/weekly_backup_job.dart';
import '../../core/capture_inbox/payment_notifier.dart';
import '../../core/capture_inbox/sms_scanner.dart';
import '../../core/card_bills/card_bills.dart';
import '../../core/database/app_database.dart';
import '../../core/reminders/task_reminders.dart';
import '../../core/wellbeing/wellbeing_daily_job.dart';

/// Every background job the app can run (ADR 0013). Engines and features
/// add theirs here as they are built.
List<BackgroundJob> appJobs(AppDatabase database) {
  final notifier = paymentNotifierFor(database);
  return [
    // New SMS into the Review Inbox (ADR 0007); does nothing until SMS
    // capture is turned on, so never in the store build.
    smsScanJob(
      database,
      notifier,
      isOnScreen: _isOnScreen,
      // A card bill paid more waits as an adjustment, announced with them.
      afterScan: () => cardBillsFor(database).syncAdjustments(),
    ),
    // A payment notification's button (ADR 0008).
    NoticeActionJob(notifier),
    // A task reminder's Done (Phase 7, part 3).
    taskActionJobFor(database),
    // The weekly automatic backup, while charging (Phase 8, part 4).
    weeklyBackupJobFor(database),
    // Screen time's finished days, saved about once a day (Phase 9, part 2).
    wellbeingDailyJobFor(database),
    // The Phase 0B spike lab only exists in profile builds.
    if (kProfileMode) ...selfTestJobs(database),
  ];
}

/// The headless engine has no screen, so its state is never resumed.
bool _isOnScreen() => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
