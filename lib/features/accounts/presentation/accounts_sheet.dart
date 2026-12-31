import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_card_chip.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'account_details_sheet.dart';
import 'account_look.dart';
import 'add_account_sheet.dart';
import 'get_paid_sheet.dart';
import 'providers/accounts_providers.dart';
import 'short_dates.dart';
import 'wallet_card.dart';
import 'wallet_detail.dart';

/// Opens one account's expenses for this month, or for a card's [bill]
/// running now, from its first day to its billing date. `app/` passes it
/// in, because that list belongs to Expenses (architecture rule 3).
typedef ViewAccountExpenses = Future<void> Function(
  BuildContext context,
  String accountId, {
  ({DateTime from, DateTime last})? bill,
});

/// Opens Accounts and cards as a tall sheet over the whole app, tab bar
/// included (owner, 18 Nov 2026: a sheet, not a page).
Future<void> showAccountsSheet(
  BuildContext context, {
  ViewAccountExpenses? onViewExpenses,
  DateTime Function() clock = DateTime.now,
}) => showLoopdSheet<void>(
  context: context,
  tall: true,
  builder: (_) => AccountsSheet(onViewExpenses: onViewExpenses, clock: clock),
);

/// The wallet (mockup `Wallet.dc.html`, screens A1 to A4). Loopd records
/// spending only (owner, 23 Nov 2026), so each card shows what it spent on
/// the bill running now, or this month without a billing date; Cash shows
/// this month; a bank account shows no amount (owner, 10 Dec 2026). Tapping one moves it to the top while the others slide down and
/// fade, then its details rise in. Back plays the same motion in reverse.
class AccountsSheet extends ConsumerStatefulWidget {
  const AccountsSheet({this.onViewExpenses, this.clock = DateTime.now, super.key});

  final ViewAccountExpenses? onViewExpenses;

  /// The current time; replaced in tests.
  final DateTime Function() clock;

  /// Finds the loaded wallet in tests.
  static const listKey = ValueKey('accounts-list');

  /// The part the cards scroll in, with rounded top corners.
  static const stackKey = ValueKey('accounts-stack');

  @override
  ConsumerState<AccountsSheet> createState() => _AccountsSheetState();
}

class _AccountsSheetState extends ConsumerState<AccountsSheet> with TickerProviderStateMixin {
  static const _step = 76.0;

  /// How much of each credit card shows above the next: only its top row,
  /// the name, bank and the bill's days, not the chip and waves below it
  /// (owner, 13 Dec 2026). The last card shows in full.
  static const _cardStep = 56.0;

  /// A section's title over its stack, and the space after a stack (owner,
  /// 7 Dec 2026: cards and accounts apart).
  static const _titleHeight = 34.0;
  static const _sectionGap = 22.0;

  /// Space above the first title, below the banner (owner, 7 Dec 2026).
  static const _topGap = 16.0;

  /// Taller with the phone's text size, so its three lines fit.
  static double _bannerHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1).scale(124);
  static const _barHeight = 44.0;
  static const _openTime = Duration(milliseconds: 1040);
  static const _closeTime = Duration(milliseconds: 900);
  static const _easeOut = Cubic(0.22, 0.8, 0.24, 1);

  /// Add: as big as the + button on the tabs, with room below it and on
  /// its right (owner, 1 and 2 Dec 2026). It rises from below the screen, past the sheet's own
  /// bottom padding: fast first, then slow.
  static const _addSize = 60.0;
  static const _addMargin = 30.0;
  static const _addRight = 15.0;
  static const _addTravel = _addSize + _addMargin + 28 + LoopdSpace.sm;
  // Faster than before (owner, 12 Dec 2026: it was slow).
  static const _addTime = Duration(milliseconds: 280);
  static const _easeIn = Curves.easeOutCubic;

  /// 0 is the stack and 1 is one card open. Reversing it is the Back motion.
  late final _open = AnimationController(vsync: this, duration: _openTime, reverseDuration: _closeTime);

  /// The cards dealing in when the sheet opens.
  late final _deal = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  /// Add rising from the bottom. It goes back down when a card opens.
  late final _add = AnimationController(vsync: this, duration: _addTime);
  final _scroll = ScrollController();

  /// The opened card; kept while the Back motion plays.
  String? _openId;

  /// How far the stack was scrolled when the card was opened.
  double _openedAt = 0;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _open.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        setState(() => _openId = null);
        _showAdd();
      }
    });
    _deal
      ..addStatusListener((_) => _showAdd())
      ..addListener(_showAdd);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = LoopdMotion.of(context);
    final reduced = motion.reduced;
    _add
      ..duration = reduced ? Duration.zero : _addTime
      ..reverseDuration = motion.standard;
    _open
      ..duration = reduced ? Duration.zero : _openTime
      ..reverseDuration = reduced ? Duration.zero : _closeTime;
    if (!_started) {
      _started = true;
      if (reduced) {
        _deal.value = 1;
      } else {
        _deal.forward();
      }
    }
  }

  @override
  void dispose() {
    _open.dispose();
    _deal.dispose();
    _add.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openCard(WalletItem item) {
    setState(() {
      _openId = item.id;
      _openedAt = _scroll.hasClients ? _scroll.offset : 0;
    });
    _add.reverse();
    _open.forward();
  }

  void _close() => _open.reverse();

  /// The days of a card's bill running now, first and last; null for a
  /// month's spending.
  static ({DateTime from, DateTime last})? _billOf(WalletItem item) => switch ((item.spentFrom, item.spentLast)) {
    (final from?, final last?) => (from: from, last: last),
    _ => null,
  };

  Future<void> _addAccount() async {
    final added = await showAddAccountSheet(context, kind: AccountKind.bank);
    if (added != null && mounted) showLoopdToast(context, 'Added $added');
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    // This month, and every card's bill running now.
    final range = WalletItem.range(now);
    final reportAsync = ref.watch(walletSpendingProvider(range.from, range.to));
    final banksAsync = ref.watch(accountsOfKindProvider(AccountKind.bank));
    final cardsAsync = ref.watch(accountsOfKindProvider(AccountKind.creditCard));
    final billsAsync = ref.watch(runningBillsProvider(DateTime(now.year, now.month, now.day)));
    final all = [reportAsync, banksAsync, cardsAsync, billsAsync];
    if (all.any((a) => a.hasError)) {
      return const Align(
        alignment: Alignment.topCenter,
        child: LoopdErrorNote('Accounts could not be loaded. Close this and open it again.'),
      );
    }
    if (!all.every((a) => a.hasValue)) {
      return const Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: 72),
          child: LoopdShimmer(
            label: 'Loading accounts and cards',
            child: Column(
              children: [LoopdSkeleton.card(height: 180), SizedBox(height: 14), LoopdSkeleton.card(height: 180)],
            ),
          ),
        ),
      );
    }

    final report = reportAsync.requireValue;
    final items = WalletItem.all(
      cards: cardsAsync.requireValue,
      banks: banksAsync.requireValue,
      spending: report,
      bills: billsAsync.requireValue,
      now: now,
    );
    final opened = items.where((item) => item.id == _openId).firstOrNull;
    if (_openId != null && opened == null) {
      // The opened account was just removed: back to the stack.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _open.value = 0;
        setState(() => _openId = null);
      });
    }

    return PopScope(
      canPop: _openId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnimatedBuilder(
        key: AccountsSheet.listKey,
        animation: Listenable.merge([_open, _deal]),
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              progress: _open.value,
              deal: _deal.value,
              height: lerpDouble(
                _bannerHeight(context),
                _barHeight,
                const Interval(0, 0.42, curve: _easeOut).transform(_open.value),
              )!,
              totalPaise: WalletItem.monthOf(report, now).totalPaise,
              now: now,
              title: opened == null ? '' : (opened.isCard ? 'Credit card' : (opened.isBank ? 'Bank account' : 'Cash')),
              onBack: _close,
            ),
            const SizedBox(height: LoopdSpace.lg),
            Expanded(
              // Add rises from below the sheet's own edge.
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    // The top stays rounded while the cards scroll, instead
                    // of being cut off flat (owner, 1 Dec 2026).
                    child: ClipRRect(
                      key: AccountsSheet.stackKey,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(WalletCard.radius)),
                      child: _stage(items, opened, now),
                    ),
                  ),
                  _addButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Floats over the cards, so it can be reached however many there are
  /// (owner, 1 Dec 2026). It is not there at all until the cards have dealt
  /// in; then it rises from the bottom, fast at first and slow at the end.
  Widget _addButton() => Positioned(
    right: _addRight,
    bottom: _addMargin,
    child: AnimatedBuilder(
      animation: _add,
      // Nothing to see, tap or read out until it starts to come in.
      builder: (context, button) => _add.isDismissed
          ? const SizedBox.shrink()
          : Transform.translate(
              offset: Offset(0, _addTravel * (1 - _easeIn.transform(_add.value))),
              child: IgnorePointer(ignoring: _openId != null, child: button),
            ),
      child: LoopdRoundButton(
        icon: Icons.add_rounded,
        iconSize: 30,
        size: _addSize,
        label: 'Add account or card',
        background: context.colors.buttonFill,
        foreground: context.colors.onButton,
        onTap: _addAccount,
      ),
    ),
  );

  /// Brings Add in once the cards have mostly dealt in and no card is open.
  /// It no longer waits for the last card to settle (owner, 12 Dec 2026).
  void _showAdd() {
    if (!mounted || _add.status.isForwardOrCompleted) return;
    if (_deal.value >= _addAfterDeal && _open.isDismissed) _add.forward();
  }

  /// How far the deal has gone when Add starts to rise.
  static const _addAfterDeal = 0.55;

  /// Where each card rests, and each section title: Cards, Accounts (bank
  /// accounts), then Cash, each its own stack (owner, 7 Dec 2026). A section
  /// with nothing in it is left out.
  ({List<double> tops, List<bool> first, List<(String, double)> titles, double height}) _layout(
    List<WalletItem> items,
  ) {
    final tops = <double>[];
    final first = <bool>[];
    final titles = <(String, double)>[];
    var y = _topGap;
    for (final (title, inSection) in [
      ('Cards', (WalletItem i) => i.isCard),
      ('Accounts', (WalletItem i) => i.isBank),
      ('Cash', (WalletItem i) => i.isCash),
    ]) {
      final section = items.where(inSection).toList();
      if (section.isEmpty) continue;
      if (titles.isNotEmpty) y += _sectionGap;
      titles.add((title, y));
      y += _titleHeight;
      final step = section.first.isCard
          ? MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1).scale(_cardStep)
          : _step;
      for (final (k, _) in section.indexed) {
        tops.add(y + k * step);
        first.add(k == 0);
      }
      y += (section.length - 1) * step + WalletCard.height;
    }
    return (tops: tops, first: first, titles: titles, height: y);
  }

  Widget _stage(List<WalletItem> items, WalletItem? opened, DateTime now) {
    final progress = _open.value;
    final openIndex = opened == null ? -1 : items.indexOf(opened);
    final layout = _layout(items);
    final stackHeight = layout.height;
    // Titles step aside with the other cards while one is open.
    final titleOpacity =
        (1 - const Interval(0, 0.5, curve: _easeOut).transform(progress)) *
        const Interval(0, 0.58, curve: _easeOut).transform(_deal.value);
    return LayoutBuilder(
      builder: (context, constraints) {
        // While a card is open the content stays tall enough that the place
        // it was opened from cannot be scrolled away.
        // Room to scroll the last card clear of Add.
        final content = stackHeight + LoopdSpace.lg + _addSize + _addMargin;
        final height = opened == null ? content : math.max(content, _openedAt + constraints.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                controller: _scroll,
                physics: opened == null ? null : const NeverScrollableScrollPhysics(),
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      if (titleOpacity > 0)
                        for (final (title, top) in layout.titles)
                          Positioned(
                            left: LoopdSpace.xs,
                            right: 0,
                            top: top,
                            height: _titleHeight,
                            child: Opacity(
                              opacity: titleOpacity,
                              child: Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  style: LoopdType.small.copyWith(
                                    color: context.colors.textMuted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      for (final (i, item) in items.indexed)
                        _card(item, i, items.length, openIndex, rest: layout.tops[i], first: layout.first[i]),
                    ],
                  ),
                ),
              ),
            ),
            if (opened != null && opened.isBank)
              // In the card's bottom right corner (mockup 36a), moving up with
              // it from the tap on (owner, 1 Jan 2027).
              Positioned(
                right: LoopdSpace.md,
                top:
                    _openedTop(layout.tops[openIndex], progress) -
                    _openedAt +
                    WalletCard.height -
                    MyQrButton.height -
                    LoopdSpace.md,
                child: Opacity(
                  opacity: const Interval(0.05, 0.3).transform(progress),
                  child: MyQrButton(
                    colour: bankColour(opened.account?.bankName, context.colors),
                    onTap: () => showGetPaidSheet(context, accountId: opened.id),
                  ),
                ),
              ),
            if (opened != null)
              Positioned(
                left: 0,
                right: 0,
                top: WalletCard.height + 14,
                bottom: 0,
                child: WalletDetail(
                  item: opened,
                  progress: progress,
                  now: now,
                  onViewExpenses: widget.onViewExpenses == null
                      ? null
                      // The list is this month's, or a card's bill running
                      // now: with nothing in it, a toast says so instead of
                      // an empty sheet (owner, 9 Dec 2026).
                      : () => opened.expenses == 0
                            ? showLoopdToast(
                                context,
                                'No expenses on ${opened.name} ${opened.spentWhen}',
                                kind: LoopdToastKind.info,
                              )
                            : widget.onViewExpenses!(context, opened.id, bill: _billOf(opened)),
                  onDetails: opened.account == null
                      ? null
                      : () => showAccountDetailsSheet(context, opened.account!, clock: widget.clock),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Where the opened card is on its way up from [rest].
  double _openedTop(double rest, double progress) =>
      lerpDouble(rest, _openedAt, const Interval(0.03, 0.62, curve: _easeOut).transform(progress))!;

  /// One card's place in the motion. The cards keep their stack order, so
  /// each one settles back over the one above it.
  Widget _card(WalletItem item, int index, int count, int openIndex, {required double rest, required bool first}) {
    final progress = _open.value;
    var top = rest;
    var opacity = 1.0;
    var scale = 1.0;
    if (openIndex == index) {
      top = _openedTop(rest, progress);
    } else if (openIndex >= 0) {
      final wait = (index - openIndex).abs() * 0.03;
      final away = Interval(wait, math.min(wait + 0.5, 1), curve: _easeOut).transform(progress);
      top = rest + 190 * away;
      opacity = 1 - away;
      scale = 1 - 0.05 * away;
    }
    // Fully faded away: out of the tree, and so out of reach of a screen reader.
    if (opacity == 0) return const Positioned(left: 0, top: 0, width: 0, height: 0, child: SizedBox.shrink());
    final start = count <= 1 ? 0.0 : index / count * 0.42;
    final dealt = Interval(start, math.min(start + 0.58, 1), curve: _easeOut).transform(_deal.value);
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      height: WalletCard.height,
      child: IgnorePointer(
        ignoring: openIndex >= 0,
        child: ExcludeSemantics(
          excluding: openIndex >= 0 && openIndex != index,
          child: Opacity(
            opacity: opacity * dealt,
            child: Transform.translate(
              offset: Offset(0, 120 * (1 - dealt)),
              child: Transform.scale(
                scale: scale * (0.92 + 0.08 * dealt),
                alignment: Alignment.topCenter,
                child: WalletCard(
                  item: item,
                  overlaps: !first && openIndex != index,
                  onTap: openIndex >= 0 ? null : () => _openCard(item),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The soft periwinkle banner over the stack, or the short bar with Back
/// while a card is open. They cross-fade with the wallet's motion.
class _Header extends StatelessWidget {
  const _Header({
    required this.progress,
    required this.deal,
    required this.height,
    required this.totalPaise,
    required this.now,
    required this.title,
    required this.onBack,
  });

  final double progress;
  final double deal;
  final double height;
  final int totalPaise;
  final DateTime now;
  final String title;
  final VoidCallback onBack;

  static const _background = Color(0xFFE3E6FF);
  static const _text = Color(0xFF1B1F4B);
  static const _soft = Color(0xFF4C5190);

  Widget _fanCard(double right, double top, double angle, Color colour, double wait, {bool chip = false}) {
    final value = Interval(wait, math.min(wait + 0.6, 1), curve: const Cubic(0.2, 0.85, 0.25, 1)).transform(deal);
    return Positioned(
      right: right,
      top: top,
      child: Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(-26 * (1 - value), 14 * (1 - value)),
          child: Transform.rotate(
            angle: angle * value * math.pi / 180,
            child: Container(
              width: 74,
              height: 48,
              decoration: BoxDecoration(
                color: colour,
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [BoxShadow(color: Color(0x240D0F14), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: chip
                  ? Align(
                      alignment: Alignment.topLeft,
                      child: const Padding(padding: EdgeInsets.only(left: 8, top: 10), child: LoopdCardChip(width: 15)),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bannerShown = 1 - const Interval(0, 0.27).transform(progress);
    final barShown = const Interval(0.15, 0.42).transform(progress);
    final amount = formatRupees(totalPaise);
    final month = longMonth(now);
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (bannerShown > 0)
            Positioned(
              left: 0,
              right: 0,
              top: -10 * (1 - bannerShown),
              height: _AccountsSheetState._bannerHeight(context),
              child: Opacity(
                opacity: bannerShown,
                child: Semantics(
                  container: true,
                  header: true,
                  label: 'Accounts and cards, $amount spent in $month',
                  excludeSemantics: true,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(color: _background, borderRadius: BorderRadius.circular(24)),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Accounts & cards',
                              style: LoopdType.label.copyWith(color: _text, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  amount,
                                  style: LoopdType.amountLarge.copyWith(
                                    color: _text,
                                    fontSize: 34,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                              ),
                            ),
                            Text('spent in $month', style: LoopdType.small.copyWith(color: _soft)),
                          ],
                        ),
                        _fanCard(28, 10, -16, const Color(0xFFCDB8FF), 0.12),
                        _fanCard(12, 19, -4, const Color(0xFFFFD08F), 0.2),
                        _fanCard(-4, 32, 9, const Color(0xFFA5D8FF), 0.28, chip: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (barShown > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 10 * (1 - barShown),
              height: _AccountsSheetState._barHeight,
              child: Opacity(
                opacity: barShown,
                child: Row(
                  children: [
                    Semantics(
                      container: true,
                      child: LoopdRoundButton(
                        icon: Icons.chevron_left_rounded,
                        iconSize: 24,
                        label: 'Back to all accounts and cards',
                        background: c.surfaceRaised,
                        foreground: c.textPrimary,
                        onTap: onBack,
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: LoopdType.heading.copyWith(color: c.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: LoopdSize.minTouch),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
