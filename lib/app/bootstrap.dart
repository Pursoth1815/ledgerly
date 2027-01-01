import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/background/job_runner.dart';
import '../core/backup/backup_engine.dart';
import '../core/backup/backup_platform.dart';
import '../core/capture_inbox/bank_emails.dart';
import '../core/database/app_database.dart';
import '../core/database/database_opener.dart';
import '../core/errors/app_exception.dart';
import '../core/ledger/ledger_engine.dart';
import '../core/logging/log_store.dart';
import '../core/logging/logging_setup.dart';
import '../core/platform/platform_api.g.dart';
import '../core/security/database_key_store.dart';
import '../core/settings/app_lock_setting.dart';
import '../core/settings/profile_name_setting.dart';
import '../core/settings/setup_setting.dart';
import '../core/settings/theme_setting.dart';
import '../core/vault/vault_engine.dart';
import '../design_system/font_licenses.dart';
import 'app.dart';
import 'background/app_jobs.dart';
import 'config/app_config.dart';
import 'opening/opening_screen.dart';
import 'startup_failure_app.dart';

final _log = Logger('app.bootstrap');

/// Starts the app (ADR 0001): logging, flavour config, the encrypted
/// database, then the first frame, or a festival's opening screen before it. If the data cannot be opened, a failure
/// screen is shown and nothing is touched.
///
/// On Android the app first becomes the only database writer (ADR 0013): a
/// background job that is writing stops at its next checkpoint, and then
/// continues in this engine.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only, on every screen (owner, 12 Dec 2026). The manifest says
  // so too, so Android never turns the first frame sideways.
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  // A festival's opening screen plays while the data opens (ADR 0027).
  final scene = await loadOpeningScene();
  void show(Widget app) => runApp(scene == null ? app : OpeningScreen(scene: scene, app: app));
  if (scene != null) runApp(OpeningScreen(scene: scene));
  final directory = await getApplicationSupportDirectory();
  final logs = LogStore(Directory(p.join(directory.path, 'logs')));
  configureLogging(logs);
  final config = AppConfig.fromFlavor(appFlavor);
  registerFontLicenses();
  // iOS has no background engine yet (Not Yet Verified).
  final background = defaultTargetPlatform == TargetPlatform.android ? BackgroundHostApi() : null;
  await background?.acquireWriter();

  final AppDatabase database;
  try {
    database = await openAppDatabase(keys: DatabaseKeyStore(KeyStoreApi()), directory: directory);
  } on AppException catch (error) {
    _log.severe('startup_failed code=${error.code}');
    await background?.engineFailed(error.code);
    show(StartupFailureApp(error: error));
    return;
  }
  // Cash in hand, the bookkeeping accounts and the default categories, and
  // the Vault's seven categories.
  try {
    await LedgerEngine(database).ensureDefaults();
    await VaultEngine(database).ensureDefaults();
  } on AppException catch (error) {
    _log.severe('startup_failed code=${error.code}');
    await background?.engineFailed(error.code);
    show(StartupFailureApp(error: error));
    return;
  }
  if (background != null) {
    BackgroundJobApi.setUp(JobRunner(appJobs(database)));
    await background.engineReady();
    // The weekly backup's schedule, in case a restore brought the switch
    // without it (Phase 8, part 4).
    unawaited(
      BackupEngine(database, PigeonBackupPlatform()).syncWeekly().catchError((Object error) {
        _log.warning('weekly_sync_failed type=${error.runtimeType}');
      }),
    );
  }
  // Read before the first frame, so the app never flashes the wrong theme,
  // and a locked app never shows its content first.
  final themeMode = await ThemeSettingStore(database).load();
  final appLock = await AppLockSettingStore(database).load();
  final name = await ProfileNameStore(database).load();
  final setup = await SetupStore(database).load();

  show(
    ProviderScope(
      observers: const [LogObserver()],
      overrides: [
        appConfigProvider.overrideWithValue(config),
        bankEmailsAvailableProvider.overrideWithValue(
          config.distribution == Distribution.personal && defaultTargetPlatform == TargetPlatform.android,
        ),
        appDatabaseProvider.overrideWithValue(database),
        logStoreProvider.overrideWithValue(logs),
        initialThemeModeProvider.overrideWithValue(themeMode),
        initialAppLockProvider.overrideWithValue(appLock),
        initialProfileNameProvider.overrideWithValue(name),
        initialSetupProvider.overrideWithValue(setup),
      ],
      child: const LoopdApp(),
    ),
  );
}
