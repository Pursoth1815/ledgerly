import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/settings/theme_setting.dart';
import '../design_system/loopd_theme.dart';
import '../features/app_lock/app_lock.dart';
import '../features/backup/backup.dart';
import '../features/profile/profile.dart';
import '../features/wellbeing/wellbeing.dart';
import 'router/app_router.dart';
import 'sms_auto_scan.dart';

/// The root widget: Loopd's own themes, dark and light (proposal section 18),
/// and the theme the owner chose.
class LoopdApp extends ConsumerWidget {
  const LoopdApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Loopd',
    debugShowCheckedModeBanner: false,
    theme: loopdTheme(Brightness.light),
    darkTheme: loopdTheme(Brightness.dark),
    themeMode: ref.watch(themeSettingProvider),
    // The theme switch is instant, as in the mockups.
    themeAnimationDuration: Duration.zero,
    routerConfig: ref.watch(appRouterProvider),
    // App lock covers everything, sheets and toasts included.
    // The name is asked once, inside the lock (owner, 30 Nov 2026).
    // New SMS are read on every start and every return (ADR 0007), and
    // Screen time's finished days are saved (Phase 9, part 2).
    builder: (context, child) => AppLockGate(
      child: NameGate(
        onRestore: (context) => showRestoreSheet(context).ignore(),
        child: SmsAutoScan(child: ScreenTimeCatchUp(child: child ?? const SizedBox.shrink())),
      ),
    ),
  );
}
