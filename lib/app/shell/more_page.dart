import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/capture_inbox/bank_emails.dart';
import '../../core/capture_inbox/bank_mailboxes.dart';
import '../../core/database/app_database.dart';
import '../../core/platform/shared_text.dart';
import '../../core/platform/usage_platform.dart';
import '../../core/routing/route_paths.dart';
import '../../core/settings/task_reminder_setting.dart';
import '../../core/settings/theme_setting.dart';
import '../../core/settings/vault_lock_setting.dart';
import '../../core/wellbeing/screen_time.dart';
import '../../design_system/components/loopd_button.dart';
import '../../design_system/components/loopd_page_header.dart';
import '../../design_system/components/loopd_pressable.dart';
import '../../design_system/components/loopd_switch.dart';
import '../../design_system/components/loopd_toast.dart';
import '../../design_system/loopd_colors.dart';
import '../../design_system/loopd_spacing.dart';
import '../../design_system/loopd_typography.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/backup/backup.dart';
import '../../features/expenses/expenses.dart';
import '../../features/logs/logs.dart';
import '../../features/profile/profile.dart';
import '../../features/review/review.dart';
import '../../features/tasks/tasks.dart';
import '../../features/vault/vault.dart';
import '../../features/wellbeing/wellbeing.dart';
import '../config/app_config.dart';
import 'open_accounts.dart';
import 'open_review.dart';
import 'setup_sheet.dart';
import 'setup_state.dart';

final _log = Logger('app.more');

/// More (proposal section 3, mockup `More.dc.html`), from Today's top row: the
/// Vault and Screen time tiles, then settings in six groups.
class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final build = ref.watch(appConfigProvider).distribution;
    final mailboxes = ref.watch(bankEmailsAvailableProvider)
        ? ref.watch(mailboxViewsProvider).value ?? const <MailboxView>[]
        : const <MailboxView>[];
    final on = mailboxes.any((view) => view.connected);
    final trouble = mailboxes.any((view) => view.needsPassword);
    final reminders = ref.watch(taskReminderSettingsProvider).value;
    final setup = ref.watch(setupStateProvider).value ?? const {};
    final setupOff = setup.values.where((ready) => !ready).length;
    final appLockOn = ref.watch(appLockProvider.select((s) => s.settings.enabled));
    // Screen time is Android only (proposal section 9).
    final screenTime = ref.watch(usagePlatformProvider).isAvailable;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            LoopdSpace.gutter,
            LoopdSpace.xl,
            LoopdSpace.gutter,
            LoopdSpace.xxxl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const LoopdPageHeader(title: 'More'),
            const SizedBox(height: LoopdSpace.md),
            Text(
              // What is said to the mic goes to Google (owner, 1 Jan 2027).
              'Everything you save stays on this phone.',
              style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: LoopdSpace.xl),
            Row(
              children: [
                Expanded(
                  child: _Tile(
                    title: 'Vault',
                    subtitle: _vaultText(ref.watch(vaultSummaryProvider).value),
                    icon: Icons.folder_special_outlined,
                    backdrop: Icons.shield_outlined,
                    color: c.vaultSolid,
                    onTap: () => openVault(context),
                  ),
                ),
                if (screenTime) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Tile(
                      title: 'Screen time',
                      subtitle: _screenTimeText(ref.watch(screenTimeDataProvider)),
                      icon: Icons.hourglass_empty_rounded,
                      backdrop: Icons.timer_outlined,
                      color: const Color(0xFF0F766E),
                      onTap: () => context.push(RoutePaths.screenTime),
                    ),
                  ),
                ],
              ],
            ),
            _Group(
              name: 'You',
              rows: [
                // The name and an optional picture (owner, 12 Dec 2026).
                _LinkRow(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  dot: c.vault,
                  tint: c.vaultTint,
                  onTap: () => showProfileSheet(context),
                ),
              ],
            ),
            _Group(
              name: 'Money',
              rows: [
                _LinkRow(
                  // No count on the right (owner's choice, 18 Nov 2026).
                  label: 'Accounts and cards',
                  icon: Icons.account_balance_wallet_outlined,
                  dot: c.money,
                  tint: c.moneyTint,
                  onTap: () => openAccountsSheet(context),
                ),
                _LinkRow(
                  label: 'Expense categories',
                  icon: Icons.category_outlined,
                  hint: 'Food, Travel, Shopping and your own',
                  dot: c.money,
                  tint: c.moneyTint,
                  onTap: () => showCategorySheet(context),
                ),
                // The store build never reads SMS (ADR 0017).
                if (build.readsSms)
                  _SwitchRow(
                    label: 'SMS detection',
                    icon: Icons.sms_outlined,
                    hint: 'Turns bank messages into cards to confirm',
                    dot: c.review,
                    tint: c.reviewTint,
                    value: ref.watch(smsCaptureOnProvider).value ?? false,
                    activeColor: c.review,
                    onChanged: (on) async {
                      final capture = ref.read(smsCaptureOnProvider.notifier);
                      if (!on) {
                        await capture.turnOff();
                        if (context.mounted) showLoopdToast(context, 'SMS detection is off', kind: LoopdToastKind.info);
                        return;
                      }
                      // Set up once; after that it carries on from where it stopped.
                      if (await capture.turnOnAgain()) {
                        if (context.mounted) showLoopdToast(context, 'SMS detection is on', kind: LoopdToastKind.info);
                        return;
                      }
                      if (context.mounted) await openSmsSetup(context);
                    },
                  ),
                // Gmail over IMAP, personal build on Android only (ADR 0019).
                if (ref.watch(bankEmailsAvailableProvider))
                  _LinkRow(
                    label: 'Bank emails',
                    icon: Icons.mail_outline_rounded,
                    value: on ? 'On' : null,
                    hint: trouble
                        ? 'A mailbox needs your attention'
                        : 'Checks Gmail when Loopd starts and when you pull Today down',
                    dot: c.money,
                    tint: c.moneyTint,
                    onTap: () => openBankEmails(context),
                  ),
              ],
            ),
            _Group(
              name: 'Reminders',
              rows: [
                // The name opens Task reminders (10g); the switch turns them
                // all on or off (proposal section 9).
                _SwitchRow(
                  label: 'Task reminders',
                  icon: Icons.notifications_active_outlined,
                  hint: reminders == null ? null : taskRemindersState(reminders),
                  dot: c.notes,
                  tint: c.notesTint,
                  value: reminders?.on ?? false,
                  activeColor: c.notes,
                  onTap: () => showTaskRemindersSheet(context),
                  onChanged: reminders == null
                      ? null
                      : (on) =>
                            TaskReminderSettingStore(ref.read(appDatabaseProvider)).save(reminders.copyWith(on: on)),
                ),
              ],
            ),
            _Group(
              name: 'Privacy and backup',
              rows: [
                _LinkRow(
                  label: 'App lock',
                  icon: Icons.lock_outline_rounded,
                  value: appLockOn ? 'On' : 'Off',
                  dot: c.vault,
                  tint: c.vaultTint,
                  onTap: () => showAppLockSheet(context),
                ),
                // Always on while App lock is off, so the Vault is never
                // left without a lock (owner, 11 Dec 2026).
                _SwitchRow(
                  label: 'Vault lock',
                  icon: Icons.fingerprint_rounded,
                  hint: 'Fingerprint, face or PIN each time you open the Vault',
                  dot: c.vault,
                  tint: c.vaultTint,
                  value: (ref.watch(vaultLockSettingProvider).value ?? true) || !appLockOn,
                  activeColor: c.vault,
                  onChanged: (on) async {
                    if (!on && !appLockOn) {
                      showLoopdToast(
                        context,
                        'Turn on App lock first. Without it, the Vault always asks.',
                        kind: LoopdToastKind.problem,
                      );
                      return;
                    }
                    await VaultLockSettingStore(ref.read(appDatabaseProvider)).save(on: on);
                  },
                ),
                _LinkRow(
                  label: 'Backup & restore',
                  icon: Icons.settings_backup_restore_rounded,
                  dot: c.vault,
                  tint: c.vaultTint,
                  onTap: () => showBackupSheet(context),
                ),
              ],
            ),
            _Group(
              name: 'Appearance',
              rows: [
                _SwitchRow(
                  label: 'Dark theme',
                  icon: Icons.dark_mode_outlined,
                  dot: c.themeSwitch,
                  tint: c.creditCardTint,
                  value: isDark,
                  activeColor: c.themeSwitch,
                  onChanged: (dark) => ref.read(themeSettingProvider.notifier).setDark(dark: dark),
                ),
              ],
            ),
            // Android only for now, like all of its rows (iOS: Coming Soon).
            if (defaultTargetPlatform == TargetPlatform.android)
              _Group(
                name: 'Setup and help',
                rows: [
                  // Set up Loopd (31e), hidden where there is nothing to set up.
                  if (setup.isNotEmpty)
                    _LinkRow(
                      label: 'Set up Loopd',
                      icon: Icons.checklist_rounded,
                      hint: 'What Loopd needs from this phone',
                      value: setupOff == 0 ? null : '$setupOff off',
                      valueColor: c.warning,
                      dot: c.vault,
                      tint: c.vaultTint,
                      onTap: () => openSetup(context),
                    ),
                  _LinkRow(
                    label: 'Export logs',
                    icon: Icons.receipt_long_outlined,
                    hint: 'For when something isn’t working',
                    dot: c.vault,
                    tint: c.vaultTint,
                    onTap: () => showExportLogsSheet(context),
                  ),
                  // The tester app is packed inside the personal build (32).
                  if (build == Distribution.personal)
                    _LinkRow(
                      label: 'Share Loopd Tester',
                      icon: Icons.share_outlined,
                      hint: 'The test app, for a friend’s phone',
                      dot: c.vault,
                      tint: c.vaultTint,
                      onTap: () => _shareTester(context, ref),
                    ),
                ],
              ),
            const SizedBox(height: LoopdSpace.xxl),
            Center(
              child: Text(switch (build) {
                Distribution.personal => 'Personal build',
                Distribution.store => 'Store build',
                Distribution.tester => 'Tester build',
              }, style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500)),
            ),
            if (!kReleaseMode) ...[
              const SizedBox(height: LoopdSpace.md),
              LoopdButton(
                label: 'Component gallery',
                style: LoopdButtonStyle.outlined,
                onTap: () => context.push(RoutePaths.gallery),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loopd sends nothing itself: Android's share sheet opens with the APK.
Future<void> _shareTester(BuildContext context, WidgetRef ref) async {
  String? problem;
  try {
    if (!await ref.read(shareApiProvider).shareTesterApp()) problem = 'This build has no tester app in it.';
  } on PlatformException catch (error, stack) {
    _log.warning('share_tester_failed', error, stack);
    problem = 'The tester app couldn’t be shared. Try again.';
  }
  if (problem != null && context.mounted) showLoopdToast(context, problem, kind: LoopdToastKind.problem);
}

/// The Vault tile's line, such as "27 documents · 1 expiring".
String _vaultText(VaultSummary? summary) => switch (summary) {
  null => '',
  (documents: 0, expiring: _) => 'No documents yet',
  (documents: 1, expiring: 0) => '1 document',
  (documents: final n, expiring: 0) => '$n documents',
  (documents: final n, expiring: final soon) => '${n == 1 ? '1 document' : '$n documents'} · $soon expiring',
};

/// The Screen time tile's line: today's total (mockup 10), or what to do
/// while usage access is off.
String _screenTimeText(AsyncValue<ScreenTime?> data) => switch (data) {
  AsyncData(value: null) => 'Tap to set up',
  AsyncValue(value: final ScreenTime time) => '${screenTimeText(time.today.total)} today',
  _ => '',
};

/// A solid colour tile with a large faint icon (review round 4).
class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.backdrop,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  /// The large faint picture in the bottom-right corner.
  final IconData backdrop;
  final Color color;
  final VoidCallback onTap;

  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) => LoopdPressable(
    onTap: onTap,
    label: '$title, $subtitle',
    child: Container(
      height: MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1).scale(148),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(LoopdRadius.section)),
      child: Stack(
        children: [
          // As in the mockup: 120 px, off the bottom-right corner. 8% white, so the
          // words over it still read.
          Positioned(right: -26, bottom: -28, child: Icon(backdrop, size: 120, color: _white.withValues(alpha: 0.08))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(LoopdRadius.tile),
                  ),
                  child: Icon(icon, size: 22, color: _white),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LoopdType.heading.copyWith(color: _white)),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.caption.copyWith(color: _white, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A titled group of rows on one card, with hairlines between rows.
class _Group extends StatelessWidget {
  const _Group({required this.name, required this.rows});

  final String name;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: LoopdSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(name, style: LoopdType.small.copyWith(color: c.textMuted)),
          ),
          const SizedBox(height: LoopdSpace.sm),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(LoopdRadius.card),
              border: Border.all(color: c.line),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.xxs),
              child: Column(
                children: [
                  for (final (index, row) in rows.indexed) ...[
                    if (index > 0) Divider(height: 1, thickness: 1, color: c.line),
                    row,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The coloured icon and the label, shared by both kinds of row. Each row
/// has its own icon (owner, 12 Dec 2026: no longer a dot).
class _RowStart extends StatelessWidget {
  const _RowStart({required this.label, required this.icon, required this.dot, required this.tint, this.hint});

  final String label;
  final String? hint;
  final IconData icon;
  final Color dot;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
            child: Center(child: Icon(icon, size: 18, color: dot)),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: LoopdType.body.copyWith(color: c.textPrimary)),
                  if (hint != null)
                    Text(
                      hint!,
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.icon,
    required this.dot,
    required this.tint,
    required this.onTap,
    this.value,
    this.valueColor,
    this.hint,
  });

  final String label;

  /// Stands out, such as what is still off; muted when null.
  final Color? valueColor;

  /// Muted text before the chevron, such as the phase that builds the row.
  final String? value;
  final String? hint;
  final IconData icon;
  final Color dot;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: value == null ? label : '$label, $value',
      pressedScale: 0.99,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Row(
          children: [
            _RowStart(label: label, hint: hint, icon: icon, dot: dot, tint: tint),
            if (value != null)
              Text(
                value!,
                style: LoopdType.small.copyWith(
                  color: valueColor ?? c.textMuted,
                  fontWeight: valueColor == null ? FontWeight.w500 : FontWeight.w800,
                ),
              ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.icon,
    required this.dot,
    required this.tint,
    required this.value,
    required this.activeColor,
    required this.onChanged,
    this.hint,
    this.onTap,
  });

  /// Opens the setting's own page, from its name.
  final VoidCallback? onTap;

  final String label;
  final String? hint;
  final IconData icon;
  final Color dot;
  final Color tint;
  final bool value;
  final Color activeColor;

  /// Null until the feature behind the switch is built: the switch is faded.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 58),
    child: Row(
      children: [
        if (onTap case final open?)
          Expanded(
            child: LoopdPressable(
              onTap: open,
              label: 'Open $label',
              pressedScale: 0.99,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 58),
                child: Row(
                  children: [_RowStart(label: label, hint: hint, icon: icon, dot: dot, tint: tint)],
                ),
              ),
            ),
          )
        else
          _RowStart(label: label, hint: hint, icon: icon, dot: dot, tint: tint),
        Opacity(
          opacity: onChanged == null ? 0.4 : 1,
          child: LoopdSwitch(label: label, value: value, activeColor: activeColor, onChanged: onChanged),
        ),
      ],
    ),
  );
}
