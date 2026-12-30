import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/app.dart';
import 'package:loopd/app/config/app_config.dart';
import 'package:loopd/core/backup/backup_platform.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/capture_inbox/bank_mailboxes.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/payment_notifier.dart';
import 'package:loopd/core/capture_inbox/sms_scanner.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/logging/log_store.dart';
import 'package:loopd/core/platform/journey_platform.dart';
import 'package:loopd/core/platform/place_finder.dart';
import 'package:loopd/core/platform/shared_text.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/platform/usage_platform.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/security/device_auth.dart';
import 'package:loopd/core/settings/app_lock_setting.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';
import 'package:loopd/core/settings/notice_setting.dart';
import 'package:loopd/core/settings/profile_answers_setting.dart';
import 'package:loopd/core/settings/profile_name_setting.dart';
import 'package:loopd/core/settings/setup_setting.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';
import 'package:loopd/core/settings/theme_setting.dart';
import 'package:loopd/core/shows/shows_engine.dart';
import 'package:loopd/features/app_lock/app_lock.dart';
import 'package:loopd/features/capture/presentation/providers/capture_providers.dart';

import 'fake_backup_platform.dart';
import 'fake_device_auth.dart';
import 'fake_journey_platform.dart';
import 'fake_mail_api.dart';
import 'fake_notice_api.dart';
import 'fake_place_finder.dart';
import 'fake_share_api.dart';
import 'fake_sms_api.dart';
import 'fake_ticket_files.dart';
import 'fake_usage_platform.dart';
import 'fake_vault_files.dart';

/// Pumps the whole app on an in-memory database. Returns the database so a
/// test can check what was saved.
Future<AppDatabase> pumpLoopdApp(
  WidgetTester tester, {
  Distribution distribution = Distribution.personal,
  ThemeMode theme = ThemeMode.dark,
  AppLockSettings appLock = const AppLockSettings(),
  DeviceAuth? device,
  DateTime Function()? lockClock,
  String? name = 'Asha Kumar',
  FakeNoticeApi? notices,
  FakeShareApi? share,
  FakeTicketFiles? files,
  FakeVaultFiles? vaultFiles,
  FakeJourneyPlatform? journeys,
  FakePlaceFinder? places,
  FakeMailApi? mail,
  DateTime Function()? mailClock,
  FakeUsagePlatform? usage,
  bool askLinks = false,
  SetupReason? setup,
  FakeSmsApi? sms,
  FakeBackupPlatform? backup,
  LogStore? logs,
  Random? random,
  Future<void> Function(AppDatabase database)? seed,
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Drift otherwise closes streams on a timer, which a widget test reports
  // as still pending.
  final database = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
  addTearDown(database.close);
  // Profile's question for the links would open over every test's page.
  if (!askLinks) await ProfileAnswersStore(database).markLinksAsked();
  await seed?.call(database);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig(distribution: distribution)),
        appDatabaseProvider.overrideWithValue(database),
        initialThemeModeProvider.overrideWithValue(theme),
        initialAppLockProvider.overrideWithValue(appLock),
        initialProfileNameProvider.overrideWithValue(name),
        initialSetupProvider.overrideWithValue(setup),
        if (sms != null)
          smsScannerProvider.overrideWith(
            (ref) => SmsScanner(sms, ref.watch(captureInboxEngineProvider), SmsCaptureSettingStore(database)),
          ),
        if (random != null) decideRandomProvider.overrideWithValue(random),
        if (logs != null) logStoreProvider.overrideWithValue(logs),
        if (backup != null) backupPlatformProvider.overrideWithValue(backup),
        deviceAuthProvider.overrideWithValue(device ?? FakeDeviceAuth()),
        shareApiProvider.overrideWithValue(share ?? FakeShareApi()),
        ticketFilesProvider.overrideWithValue(files ?? FakeTicketFiles()),
        vaultFilesProvider.overrideWithValue(vaultFiles ?? FakeVaultFiles()),
        placeFinderProvider.overrideWithValue(places ?? FakePlaceFinder()),
        journeyPlatformProvider.overrideWithValue(journeys ?? FakeJourneyPlatform()),
        // Screen time: usage access off unless a test turns it on.
        usagePlatformProvider.overrideWithValue(usage ?? FakeUsagePlatform(access: false)),
        if (lockClock != null) appLockClockProvider.overrideWithValue(lockClock),
        // Bank emails from Gmail, as on Android's personal build (ADR 0019).
        if (mail != null) ...[
          bankEmailsAvailableProvider.overrideWithValue(true),
          bankMailboxesProvider.overrideWith(
            (ref) => BankMailboxes(
              mail,
              BankMailboxStore(database),
              ref.watch(captureInboxEngineProvider),
              ref.watch(ledgerEngineProvider),
              ref.watch(showsEngineProvider),
              clock: mailClock,
            ),
          ),
        ],
        if (notices != null)
          paymentNoticesProvider.overrideWith(
            (ref) => PaymentNotifier(
              notices,
              ref.watch(captureInboxEngineProvider),
              ref.watch(ledgerEngineProvider),
              NoticeSettingStore(database),
            ),
          ),
      ],
      child: const LoopdApp(),
    ),
  );
  // Runs before the database closes, even when the test fails part way:
  // the app is taken down and its pending queries finish, so closing the
  // database never waits on fake time that no longer moves.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
  await tester.pumpAndSettle();
  return database;
}
