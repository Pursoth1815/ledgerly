import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/backup/backup_engine.dart';
import '../../core/platform/journey_platform.dart';
import '../../core/platform/usage_platform.dart';
import '../../core/routing/route_paths.dart';
import '../../core/settings/setup_setting.dart';
import '../../design_system/components/loopd_button.dart';
import '../../design_system/components/loopd_setup_parts.dart';
import '../../design_system/components/loopd_sheet.dart';
import '../../design_system/components/loopd_switch.dart';
import '../../design_system/loopd_colors.dart';
import '../../design_system/loopd_motion.dart';
import '../../design_system/loopd_spacing.dart';
import '../../design_system/loopd_typography.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/backup/backup.dart';
import '../../features/review/review.dart';
import '../../features/wellbeing/wellbeing.dart';
import 'open_accounts.dart';
import 'setup_state.dart';

final _log = Logger('app.setup');

/// Opens Set up Loopd (Phase 14, part 3, mockups 31b to 31d), then the Review
/// Inbox if the SMS step was left with "Review them". [reason] is why it
/// opened by itself; null from More.
Future<void> openSetup(BuildContext context, {SetupReason? reason}) async {
  final review = await showLoopdSheet<SmsSetupResult>(
    context: context,
    builder: (_) => SetupSheet(reason: reason),
  );
  if (review == null || !context.mounted) return;
  final bank = review.bankCode;
  await context.push(bank == null ? RoutePaths.review : '${RoutePaths.review}?bank=$bank');
}

/// Everything Loopd needs from the phone, one switch each. Android lets no
/// app switch these on by itself, so opened by itself the switches say what
/// the owner wants, all on, and one button then asks for each, in order.
/// After that, and from More, a switch does its own step at once.
class SetupSheet extends ConsumerStatefulWidget {
  const SetupSheet({this.reason, super.key});

  final SetupReason? reason;

  static const buttonKey = ValueKey('setup-button');
  static ValueKey<String> switchKey(SetupItem item) => ValueKey('setup-${item.name}');

  @override
  ConsumerState<SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<SetupSheet> {
  final _wanted = SetupItem.values.toSet();
  late bool _choosing = widget.reason != null;
  bool _busy = false;
  SmsSetupResult? _review;

  JourneyPlatform get _journeys => ref.read(journeyPlatformProvider);

  // --- The steps -------------------------------------------------------------

  Future<void> _turnOnAll(Iterable<SetupItem> items) async {
    setState(() => _busy = true);
    for (final item in items) {
      await _untilUnlocked();
      if (!mounted) return;
      await _step(item, on: true);
      if (!mounted) return;
    }
    setState(() {
      _busy = false;
      // From here the switches show what the phone allowed.
      _choosing = false;
    });
  }

  Future<void> _change(SetupItem item, {required bool on}) async {
    if (_choosing) {
      setState(() => on ? _wanted.add(item) : _wanted.remove(item));
      return;
    }
    setState(() => _busy = true);
    await _step(item, on: on);
    if (mounted) setState(() => _busy = false);
  }

  /// One step, until it is answered. A step that fails counts as refused.
  Future<void> _step(SetupItem item, {required bool on}) async {
    try {
      await (on ? _turnOn(item) : _turnOff(item));
    } on Object catch (error) {
      _log.warning('setup_step_failed step=${item.name} type=${error.runtimeType}');
    }
    if (!mounted) return;
    ref.invalidate(setupStateProvider);
    await ref.read(setupStateProvider.future);
  }

  Future<void> _turnOn(SetupItem item) async {
    switch (item) {
      case SetupItem.sms:
        if (await ref.read(smsCaptureOnProvider.notifier).turnOnAgain() || !mounted) return;
        _review = await showSmsSetupSheet(context) ?? _review;
      case SetupItem.notifications:
        if (await _journeys.needsNotificationPermission()) return _journeys.askNotificationPermission();
        await _visit(_journeys.openNotificationSettings);
      case SetupItem.alarms:
        // Allow alarms (T7) has nothing left to explain.
        await _journeys.markAlarmsAsked();
        await _visit(_journeys.openAlarmSettings);
      case SetupItem.fullScreen:
        await _visit(_journeys.openOverOtherApps);
      case SetupItem.battery:
        await _visit(_journeys.askBatteryUnrestricted);
      case SetupItem.gmail:
        await _gmail();
      case SetupItem.screenTime:
        await showUsageAccessSheet(context);
      case SetupItem.backup:
        final backup = ref.read(backupEngineProvider);
        final isSetUp = (await backup.watchStatus().first).isSetUp;
        if (!mounted || !(isSetUp || await showBackupSetupSheet(context))) return;
        await backup.setWeekly(on: true);
    }
  }

  Future<void> _turnOff(SetupItem item) => switch (item) {
    SetupItem.sms => ref.read(smsCaptureOnProvider.notifier).turnOff(),
    SetupItem.backup => ref.read(backupEngineProvider).setWeekly(on: false),
    SetupItem.gmail => _gmail(),
    // Android's own: only its settings can take them away.
    SetupItem.notifications => _visit(_journeys.openNotificationSettings),
    SetupItem.alarms => _visit(_journeys.openAlarmSettings),
    SetupItem.fullScreen => _visit(_journeys.openOverOtherApps),
    SetupItem.battery => _visit(ref.read(usagePlatformProvider).openAppInfo),
    SetupItem.screenTime => _visit(ref.read(usagePlatformProvider).openUsageAccess),
  };

  /// Bank emails, and back to it once an alert email was added in Accounts.
  Future<void> _gmail() async {
    while (mounted && await showBankEmailSheet(context) == BankEmailResult.openAccounts && mounted) {
      await openAccountsSheet(context);
    }
  }

  // --- Leaving for Android's settings and coming back --------------------------

  /// Opens one of Android's pages and waits until Loopd is back.
  Future<void> _visit(Future<void> Function() open) async {
    // Android's last question may still be closing.
    await _untilShown();
    final back = _untilShown(afterLeaving: true);
    await open();
    await back;
    await _untilUnlocked();
  }

  static Future<void> _untilShown({bool afterLeaving = false}) {
    final shown = Completer<void>();
    var left = !afterLeaving;
    final listener = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) {
          left = true;
        } else if (left && !shown.isCompleted) {
          shown.complete();
        }
      },
    );
    final now = WidgetsBinding.instance.lifecycleState;
    if (left && (now == null || now == AppLifecycleState.resumed)) shown.complete();
    return shown.future.whenComplete(listener.dispose);
  }

  Future<void> _untilUnlocked() async {
    // After the lock has had its turn to come back.
    await Future<void>.delayed(Duration.zero);
    if (!mounted || !ref.read(appLockProvider).locked) return;
    final unlocked = Completer<void>();
    final lock = ref.listenManual(appLockProvider.select((lock) => lock.locked), (_, locked) {
      if (!locked && !unlocked.isCompleted) unlocked.complete();
    });
    await unlocked.future;
    lock.close();
  }

  // --- The sheet ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ready = ref.watch(setupStateProvider).value ?? const {};
    final count = ready.values.where((on) => on).length;
    final all = ready.isNotEmpty && count == ready.length;
    final todo = [
      for (final MapEntry(key: item, value: on) in ready.entries)
        if (!on && _wanted.contains(item)) item,
    ];
    final choosing = _choosing && !all;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(all ? 'Loopd is ready' : 'Set up Loopd', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.xs),
        Text(switch (widget.reason) {
          _ when all => 'You can change any of these later, in More.',
          SetupReason.restored when choosing => 'Your data is back. This phone needs your OK again.',
          _ when choosing => 'Switch off what you don’t want. Your phone then asks you for each one, in order.',
          _ => 'What Loopd needs from this phone. You can change any of these later, in More.',
        }, style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45)),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Row(
                spacing: 4,
                children: [
                  for (final MapEntry(key: item, value: on) in ready.entries)
                    Expanded(
                      child: AnimatedContainer(
                        duration: LoopdMotion.of(context).standard,
                        height: 6,
                        decoration: BoxDecoration(
                          color: on ? _look(c, item).colour : c.switchOff,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            Semantics(
              liveRegion: true,
              child: Text(
                all ? 'All ready' : '$count of ${ready.length} ready',
                style: LoopdType.small.copyWith(color: all ? c.money : c.textSecondary, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Scrolls when the text is large, so the button always shows.
        Flexible(
          child: SingleChildScrollView(
            child: SetupBordered(
              children: [
                for (final MapEntry(key: item, value: on) in ready.entries)
                  _SetupRow(
                    item: item,
                    ready: on,
                    value: choosing && !on ? _wanted.contains(item) : on,
                    why: _why(item),
                    onChanged: _busy || (choosing && on) ? null : (value) => _change(item, on: value),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        LoopdButton(
          key: SetupSheet.buttonKey,
          label: switch (todo.length) {
            _ when _busy => 'Turning on…',
            _ when !choosing => 'Done',
            0 => 'Skip for now',
            final n when n == ready.length => 'Turn on all $n',
            final n => 'Turn on $n',
          },
          style: choosing && todo.isEmpty ? LoopdButtonStyle.outlined : LoopdButtonStyle.accent,
          onTap: _busy || ready.isEmpty
              ? null
              : choosing && todo.isNotEmpty
              ? () => _turnOnAll(todo)
              : () => Navigator.of(context).pop(_review),
        ),
      ],
    );
  }

  String _why(SetupItem item) => switch (item) {
    SetupItem.gmail when widget.reason == SetupReason.restored => 'Needs its app password',
    SetupItem.backup when widget.reason == SetupReason.restored => 'Needs a folder again',
    SetupItem.sms => 'Finds your payments',
    SetupItem.notifications => 'Payments and reminders',
    SetupItem.alarms => 'Reminders on the minute',
    SetupItem.fullScreen => 'Also while you use the phone',
    SetupItem.battery => 'Helps alerts come on time',
    SetupItem.gmail => 'Payments sent by email',
    SetupItem.screenTime => 'Your daily phone use',
    SetupItem.backup => 'Keeps your data safe',
  };
}

({String name, IconData icon, Color colour, Color tint}) _look(LoopdColors c, SetupItem item) => switch (item) {
  SetupItem.sms => (name: 'Bank SMS', icon: Icons.sms_outlined, colour: c.money, tint: c.moneyTint),
  SetupItem.notifications => (
    name: 'Notifications',
    icon: Icons.notifications_none_rounded,
    colour: c.warning,
    tint: c.warningTint,
  ),
  SetupItem.alarms => (name: 'Exact alarms', icon: Icons.alarm_rounded, colour: c.travel, tint: c.travelTint),
  SetupItem.fullScreen => (
    name: 'Full screen alarms',
    icon: Icons.fullscreen_rounded,
    colour: c.task,
    tint: c.taskTint,
  ),
  SetupItem.battery => (
    name: 'Battery: Unrestricted',
    icon: Icons.battery_charging_full_rounded,
    colour: c.cash,
    tint: c.cashTint,
  ),
  SetupItem.gmail => (
    name: 'Gmail alerts',
    icon: Icons.mail_outline_rounded,
    colour: c.creditCard,
    tint: c.creditCardTint,
  ),
  SetupItem.screenTime => (
    name: 'Screen time',
    icon: Icons.hourglass_empty_rounded,
    colour: c.wellbeing,
    tint: c.wellbeingTint,
  ),
  SetupItem.backup => (name: 'Weekly backup', icon: Icons.backup_outlined, colour: c.vault, tint: c.vaultTint),
};

class _SetupRow extends StatelessWidget {
  const _SetupRow({
    required this.item,
    required this.ready,
    required this.value,
    required this.why,
    required this.onChanged,
  });

  final SetupItem item;
  final bool ready;
  final bool value;
  final String why;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = _look(c, item);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: look.tint, borderRadius: BorderRadius.circular(13)),
              child: Icon(look.icon, size: 21, color: look.colour),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    look.name,
                    style: LoopdType.body.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    ready ? 'Ready' : why,
                    style: LoopdType.caption.copyWith(
                      color: ready ? c.money : c.textSecondary,
                      fontWeight: ready ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            LoopdSwitch(
              key: SetupSheet.switchKey(item),
              value: value,
              label: look.name,
              activeColor: look.colour,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
