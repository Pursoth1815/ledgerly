import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/platform/usage_platform.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../core/settings/theme_setting.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_card.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'backup_card.dart';
import 'bill_card.dart';
import 'providers/today_providers.dart';
import 'spending_card.dart';
import 'today_date.dart';
import 'week_strip.dart';

/// Opens Backup & restore; passed in by `app/` (architecture rule 3).
typedef OpenBackup = Future<void> Function(BuildContext context);

/// Today shows only what needs attention (proposal section 3), and hides a
/// card that has nothing to say. So far the payments to confirm, card bills,
/// Travel, Tasks, Screen time, Lending, Spending and Backup feed it; the other cards
/// arrive with their modules. With nothing to show it is all clear.
///
/// It moves to the new day by itself, at midnight and when Loopd is opened
/// again: HiOS keeps Loopd frozen overnight without closing it.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({
    required this.onBackUp,
    this.onViewBillExpenses,
    this.onReviewBillAdjustment,
    this.review,
    this.trips,
    this.tasks,
    this.screenTime,
    this.lending,
    this.clock = DateTime.now,
    super.key,
  });

  /// The Backup card opens Backup & restore and starts a backup.
  final OpenBackup onBackUp;

  /// A card bill's View expenses (B1 to B4). The list belongs to Expenses,
  /// so `app/` passes it in; without it, no card bill is shown.
  final OpenBillExpenses? onViewBillExpenses;

  /// Opens a card bill adjustment to review (B5).
  final OpenBillAdjustment? onReviewBillAdjustment;

  /// Waiting for confirmation: the detected payments (Phase 3). It belongs
  /// to the Review Inbox, so `app/` passes it in; Today shows it first,
  /// while anything waits.
  final Widget? review;

  /// Trips this week (Phase 5). It belongs to Travel, so `app/` passes it
  /// in; Today shows it second, while a ticket is to come in the next seven
  /// days.
  final Widget? trips;

  /// Tasks (Phase 7). They belong to Tasks, so `app/` passes the card in;
  /// Today shows it after Spending (owner, 11 Dec 2026), while a task overdue or due today is
  /// still open.
  final Widget? tasks;

  /// Screen time today (Phase 9, part 4). It belongs to Wellbeing, so
  /// `app/` passes it in; Today puts it after Tasks and before Lent to
  /// friends. The card hides itself when it has nothing to say, and brings
  /// its own space below. It is not something that needs attention, so All
  /// clear can show with it.
  final Widget? screenTime;

  /// Lent to friends (Phase 4). It belongs to Lending, so `app/` passes it
  /// in; Today shows it last, while anyone owes money.
  final Widget? lending;

  /// The current time; replaced in tests.
  final DateTime Function() clock;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _waitForMidnight();
  }

  /// Marks a card bill as paid, with Undo (owner, 9 Dec 2026).
  /// Looks Good on a card bill paid more (B5): saves its adjustment as a
  /// spend on the card, with Undo.
  Future<void> _saveAdjustment(TodayBill bill) async {
    final item = bill.adjustment;
    if (item == null) return;
    final inbox = ref.read(captureInboxEngineProvider);
    try {
      await inbox.confirm(item.id);
    } on InboxException {
      if (mounted) showLoopdToast(context, 'This one was already dealt with');
      return;
    }
    if (!mounted) return;
    showLoopdToast(
      context,
      'Saved ${formatRupees(item.amountPaise)} · ${bill.bill.card.nickname} card bill adjustment',
      action: 'Undo',
      onAction: () => inbox.undoConfirm(item.id),
    );
  }

  Future<void> _markPaid(CardBill bill) async {
    final bills = ref.read(cardBillsProvider);
    await bills.markPaid(bill);
    if (!mounted) return;
    showLoopdToast(
      context,
      '${bill.card.nickname} bill marked as paid',
      action: 'Undo',
      onAction: () => bills.unmarkPaid(bill),
    );
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Draws again with the current time.
  void _refresh() {
    setState(() {});
    _waitForMidnight();
  }

  void _waitForMidnight() {
    final now = widget.clock();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnight?.cancel();
    // A second late, so it is never still the old day.
    _midnight = Timer(midnight.difference(now) + const Duration(seconds: 1), _refresh);
  }

  @override
  Widget build(BuildContext context) {
    final TodayScreen(:onBackUp, :onViewBillExpenses, :review, :trips, :tasks, :screenTime, :lending, :clock) = widget;
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = clock();
    final name = ref.watch(profileNameProvider);
    final month = ref.watch(todayMonthSpendingProvider(DateTime(now.year, now.month))).value;
    final backupAsync = ref.watch(todayBackupStatusProvider);
    final backup = backupAsync.value;
    // Nothing until all are read, so All clear never flashes before a card.
    // A backup status that cannot be read shows no nudge.
    final waiting = ref.watch(inboxViewProvider);
    final lent = ref.watch(lendingReportProvider);
    final allTrips = ref.watch(todayTripsProvider);
    final allTasks = ref.watch(todayTasksProvider);
    final billsAsync = ref.watch(todayBillsProvider(DateTime(now.year, now.month, now.day)));
    final ready =
        month != null &&
        (backup != null || backupAsync.hasError) &&
        !waiting.isLoading &&
        !lent.isLoading &&
        !allTrips.isLoading &&
        !allTasks.isLoading &&
        !billsAsync.isLoading;
    // A bill that cannot be worked out shows no card.
    final bills = ready && onViewBillExpenses != null ? (billsAsync.value ?? const <TodayBill>[]) : const <TodayBill>[];
    final travelling = ready && trips != null && tripsThisWeek(allTrips.value ?? const [], now).isNotEmpty;
    final taskList = allTasks.value ?? const <Task>[];
    // Shown while a task is still open: with all of today's ticked, it has
    // nothing to say (proposal section 3; owner, 10 Dec 2026).
    final tasking = ready && tasks != null && TaskLists.due(taskList, now) > 0;
    final owed = ready && lending != null && (lent.value?.owedPaise ?? 0) > 0;
    final reviewing = ready && review != null && !(waiting.value?.withoutBillAdjustments().isEmpty ?? true);
    final spending = ready && SpendingCard.hasSomething(month);
    final backupDue = ready && backup != null && BackupCard.isDue(backup, now);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Room at the bottom for the capture button.
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 28, LoopdSpace.gutter, 120),
          children: [
            // The name is the title, because the tab bar already says Today
            // (owner, 30 Nov 2026).
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: name == null
                        ? Text('Today', style: LoopdType.display.copyWith(color: colors.textPrimary))
                        : _Greeting(name: greetingName(name)),
                  ),
                ),
                const SizedBox(width: LoopdSpace.md),
                // Screen time is Android only (proposal section 9).
                if (ref.watch(usagePlatformProvider).isAvailable) ...[
                  LoopdRoundButton(
                    icon: Icons.hourglass_empty_rounded,
                    label: 'Digital Wellbeing',
                    background: colors.wellbeingTint,
                    foreground: colors.wellbeing,
                    onTap: () => context.push(RoutePaths.screenTime),
                  ),
                  const SizedBox(width: LoopdSpace.sm),
                ],
                LoopdRoundButton(
                  icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  label: isDark ? 'Switch to light theme' : 'Switch to dark theme',
                  background: colors.surfaceRaised,
                  foreground: colors.textPrimary,
                  onTap: () => ref.read(themeSettingProvider.notifier).setDark(dark: !isDark),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: name == null
                      ? const SizedBox.shrink()
                      : Text('Today', style: LoopdType.heading.copyWith(color: colors.textSecondary)),
                ),
                ExcludeSemantics(
                  child: Text(
                    monthName(now),
                    style: LoopdType.small.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.sm),
            WeekStrip(today: now),
            const SizedBox(height: LoopdSpace.xl),
            // In the order of proposal section 3: Lent to friends, then the
            // Backup nudge last (owner, 8 Dec 2026).
            if (reviewing) ...[review, const SizedBox(height: LoopdSpace.xxl)],
            // A card bill comes next: it has a due date (round 29).
            // Several are one stack (owner, 9 Dec 2026).
            if (bills.isNotEmpty) ...[
              BillStack(
                bills: bills,
                onViewExpenses: onViewBillExpenses!,
                onMarkPaid: (bill) => _markPaid(bill.bill),
                onReviewAdjustment: widget.onReviewBillAdjustment,
                onLooksGood: _saveAdjustment,
              ),
              const SizedBox(height: LoopdSpace.lg),
            ],
            if (travelling) ...[trips, const SizedBox(height: LoopdSpace.lg)],
            // Spending before Tasks (owner, 11 Dec 2026).
            if (spending) ...[SpendingCard(month: month, now: now), const SizedBox(height: LoopdSpace.lg)],
            if (tasking) ...[tasks, const SizedBox(height: LoopdSpace.lg)],
            if (ready && screenTime != null) screenTime,
            if (owed) ...[lending, const SizedBox(height: LoopdSpace.lg)],
            if (backupDue) BackupCard(status: backup, now: now, onBackUp: () => onBackUp(context)),
            if (ready && bills.isEmpty && !reviewing && !travelling && !tasking && !owed && !spending && !backupDue)
              const _AllClear(),
          ],
        ),
      ),
    );
  }
}

/// Shown when no card has anything to say.
class _AllClear extends StatelessWidget {
  const _AllClear();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LoopdCard(
      semanticLabel: 'All clear. Nothing needs you right now.',
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: colors.moneyTint, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 24, color: colors.money),
          ),
          const SizedBox(height: LoopdSpace.lg),
          Text('All clear', style: LoopdType.heading.copyWith(color: colors.textPrimary)),
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'Nothing needs you right now. Payments to confirm, today\'s tasks, trips this week and '
            'money lent will show up here when they do.',
            style: LoopdType.body.copyWith(color: colors.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// "Hi", a waving hand, then the name (owner, 30 Nov 2026). The hand is the
/// title's own colour, white in dark mode: an emoji would always be yellow. A
/// screen reader hears only "Hi" and the name.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final style = LoopdType.display.copyWith(color: context.colors.textPrimary);
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Hi '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.waving_hand_rounded, size: 30, color: style.color),
          ),
          TextSpan(text: ' $name'),
        ],
      ),
      semanticsLabel: 'Hi $name',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
