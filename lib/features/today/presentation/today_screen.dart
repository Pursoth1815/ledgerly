import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/capture_inbox/bank_emails.dart';
import '../../../core/capture_inbox/bank_mailboxes.dart';
import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/planner/paid_expenses.dart';
import '../../../core/planner/planner_types.dart';
import '../../../core/platform/start_time.dart';
import '../../../core/platform/usage_platform.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/settings/bank_mailbox_setting.dart';
import '../../../core/settings/parking_setting.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../core/settings/profile_photo_setting.dart';
import '../../../core/settings/theme_setting.dart';
import '../../../core/shows/show_types.dart';
import '../../../core/shows/shows_engine.dart';
import '../../../core/travel/travel_types.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_card.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_pull_to_check.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../profile/profile.dart';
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
/// Tickets, Tasks, Screen time, Lending, Spending and Backup feed it; the other cards
/// arrive with their modules. With nothing to show it is all clear.
///
/// It moves to the new day by itself, at midnight and when Loopd is opened
/// again: HiOS keeps Loopd frozen overnight without closing it.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({
    required this.onBackUp,
    this.onViewBillExpenses,
    this.onReviewBillAdjustment,
    this.parked,
    this.review,
    this.shows,
    this.trips,
    this.tasks,
    this.screenTime,
    this.lending,
    this.clock = DateTime.now,
    super.key,
  });

  /// The profile picture beside the greeting, once one is set.
  static const pictureKey = ValueKey('today-profile-picture');

  /// The Backup card opens Backup & restore and starts a backup.
  final OpenBackup onBackUp;

  /// A card bill's View expenses (B1 to B4). The list belongs to Expenses,
  /// so `app/` passes it in; without it, no card bill is shown.
  final OpenBillExpenses? onViewBillExpenses;

  /// Opens a card bill adjustment to review (B5).
  final OpenBillAdjustment? onReviewBillAdjustment;

  /// Where the owner parked (Phase 13). It belongs to Parking, so `app/`
  /// passes it in; Today shows it above everything else, while something is
  /// parked.
  final Widget? parked;

  /// Waiting for confirmation: the detected payments (Phase 3). It belongs
  /// to the Review Inbox, so `app/` passes it in; Today shows it first,
  /// while anything waits.
  final Widget? review;

  /// Today's show ticket (Phase 12, part 3). It belongs to Tickets, so `app/`
  /// passes it in; it shows on the show's day only.
  final Widget? shows;

  /// Trips this week (Phase 5). It belongs to Tickets, so `app/` passes it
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
      if (mounted) showLoopdToast(context, 'This one was already dealt with', kind: LoopdToastKind.problem);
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
    final TodayScreen(:onBackUp, :onViewBillExpenses, :review, :shows, :trips, :tasks, :screenTime, :lending, :clock) =
        widget;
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
    final allShows = ref.watch(savedShowsProvider);
    final allTasks = ref.watch(todayTasksProvider);
    final spot = ref.watch(parkingProvider);
    final billsAsync = ref.watch(todayBillsProvider(DateTime(now.year, now.month, now.day)));
    // Read once is enough: while one is read again (Riverpod's isLoading is
    // true then too), the cards stay as they were, so Today never blanks and
    // draws itself again (owner, 19 Dec 2026).
    bool read(AsyncValue<Object?> value) => value.hasValue || value.hasError;
    final ready =
        month != null &&
        (backup != null || backupAsync.hasError) &&
        read(waiting) &&
        read(lent) &&
        read(allTrips) &&
        read(allShows) &&
        read(allTasks) &&
        read(spot) &&
        read(billsAsync);
    if (ready) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? ref.read(todayReadyProvider) : null);
    // A bill that cannot be worked out shows no card.
    final bills = ready && onViewBillExpenses != null ? (billsAsync.value ?? const <TodayBill>[]) : const <TodayBill>[];
    final showing = ready && shows != null && showsToday(allShows.value ?? const [], now).isNotEmpty;
    final travelling = ready && trips != null && tripsThisWeek(allTrips.value ?? const [], now).isNotEmpty;
    final taskList = allTasks.value ?? const <Task>[];
    // Shown while a task or payment is due, or a payment is due tomorrow: with all of today's ticked, it has
    // nothing to say (proposal section 3; owner, 10 Dec 2026).
    final asking =
        ref.watch(paymentQuestionProvider).value != null ||
        ref.watch(repeatQuestionProvider(taskDay(now))).value != null;
    final tasking = ready && tasks != null && (asking || TaskLists.showOnToday(taskList, now));
    final owed = ready && lending != null && (lent.value?.owedPaise ?? 0) > 0;
    final parked = ready && spot.value != null ? widget.parked : null;
    final reviewing = ready && review != null && !(waiting.value?.withoutBillAdjustments().isEmpty ?? true);
    final spending = ready && SpendingCard.hasSomething(month);
    final backupDue = ready && backup != null && BackupCard.isDue(backup, now);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _MailPull(
          now: now,
          child: ListView(
            // Pulled down to check the bank emails, short or not.
            physics: const AlwaysScrollableScrollPhysics(),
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
                          : switch (ref.watch(profilePhotoProvider).value) {
                              final photo? => _PictureGreeting(name: greetingName(name), photo: photo),
                              null => _Greeting(name: greetingName(name)),
                            },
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
              // The one card looked for in a hurry comes first (Phase 13).
              if (parked != null) ...[parked, const SizedBox(height: LoopdSpace.lg)],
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
              if (showing) ...[shows, const SizedBox(height: LoopdSpace.lg)],
              if (travelling) ...[trips, const SizedBox(height: LoopdSpace.lg)],
              // Spending before Tasks (owner, 11 Dec 2026).
              if (spending) ...[SpendingCard(month: month, now: now), const SizedBox(height: LoopdSpace.lg)],
              if (tasking) ...[tasks, const SizedBox(height: LoopdSpace.lg)],
              if (ready && screenTime != null) screenTime,
              if (owed) ...[lending, const SizedBox(height: LoopdSpace.lg)],
              if (backupDue) BackupCard(status: backup, now: now, onBackUp: () => onBackUp(context)),
              if (ready &&
                  parked == null &&
                  bills.isEmpty &&
                  !reviewing &&
                  !showing &&
                  !travelling &&
                  !tasking &&
                  !owed &&
                  !spending &&
                  !backupDue)
                const _AllClear(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pull Today down to check the bank emails (owner, 13 Dec 2026: option H
/// of round 38). Besides the check when Loopd starts, they are checked only
/// this way or with Check now. Android's personal build only; elsewhere the
/// page is not pulled.
class _MailPull extends ConsumerWidget {
  const _MailPull({required this.child, required this.now});

  final Widget child;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(bankEmailsAvailableProvider)) return child;
    const checking = PullText('Reading bank emails…', 'Read-only, from your Gmail');
    final views = ref.watch(mailboxViewsProvider).value ?? const <MailboxView>[];
    final usable = [
      for (final view in views)
        if (view.connected && !view.needsPassword) view,
    ];
    if (usable.isEmpty) {
      final idle = PullText(
        views.any((view) => view.connected) ? 'Gmail needs a new app password' : 'Gmail isn’t connected',
        'Set it up in More › Bank emails',
      );
      return LoopdPullToCheck(idle: idle, ready: idle, checking: checking, child: child);
    }
    DateTime? last;
    for (final view in usable) {
      if (view.mailbox!.checkedAt case final at? when last == null || at.isAfter(last)) last = at;
    }
    return LoopdPullToCheck(
      idle: PullText('Pull to check bank emails', last == null ? null : 'Last checked ${_checkedText(last, now)}'),
      ready: PullText('Let go to check', usable.length == 1 ? '1 mailbox' : '${usable.length} mailboxes'),
      checking: checking,
      onCheck: () async {
        final report = await ref.read(mailboxViewsProvider.notifier).check();
        final after = await ref.read(mailboxViewsProvider.future);
        final troubles = {for (final view in after) ?view.mailbox?.trouble};
        if (report.added == 0 && report.shows > 0) {
          return PullOutcome(
            report.shows == 1 ? '1 new show ticket to save' : '${report.shows} new show tickets to save',
            detail: 'Checked just now',
          );
        }
        if (report.added > 0) {
          final n = report.added;
          return PullOutcome(
            n == 1 ? '1 new payment to confirm' : '$n new payments to confirm',
            detail: 'Checked just now',
          );
        }
        if (troubles.contains(MailboxTrouble.offline)) {
          return const PullOutcome('Couldn’t reach Gmail', detail: 'Check the internet and try again', good: false);
        }
        if (troubles.contains(MailboxTrouble.password)) {
          return const PullOutcome('Gmail needs a new app password', detail: 'More › Bank emails', good: false);
        }
        if (troubles.isNotEmpty) {
          return const PullOutcome('A mailbox couldn’t be checked', detail: 'More › Bank emails', good: false);
        }
        return const PullOutcome('No new bank emails', detail: 'Checked just now');
      },
      child: child,
    );
  }

  /// "9:12 am" today, "yesterday", or "12 Dec".
  static String _checkedText(DateTime at, DateTime now) {
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) {
      final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
      return '$hour:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'am' : 'pm'}';
    }
    if (today.difference(day).inDays == 1) return 'yesterday';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${at.day} ${months[at.month - 1]}';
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

/// The greeting once a profile picture is set (owner, 13 Dec 2026, option F
/// of round 37, without its ring: owner, 13 Dec 2026): the round picture
/// beside "Hi" and the hand in small type over the name in large type. A tap
/// on the picture opens Profile. A screen reader hears "Hi" and the name, then a
/// Profile button.
class _PictureGreeting extends StatelessWidget {
  const _PictureGreeting({required this.name, required this.photo});

  final String name;
  final VaultFile photo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = LoopdType.heading.copyWith(color: c.textSecondary);
    final large = LoopdType.display.copyWith(color: c.textPrimary, fontSize: 30, height: 1.2);
    return Row(
      children: [
        LoopdPressable(
          key: TodayScreen.pictureKey,
          label: 'Profile',
          onTap: () => showProfileSheet(context),
          child: ProfileAvatar(photo: photo, size: 56),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            label: 'Hi $name',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Hi '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(Icons.waving_hand_rounded, size: 16, color: small.color),
                      ),
                    ],
                  ),
                  style: small,
                ),
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: large),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
