import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/card_bills/card_bills.dart';
import '../../../core/ledger/ledger_defaults.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';

/// Opens a card's expenses on its bill, from [from] to [last]; passed in by
/// `app/` (architecture rule 3).
typedef OpenBillExpenses = Future<void> Function(
  BuildContext context, {
  required String accountId,
  required DateTime from,
  required DateTime last,
});

/// Opens a card bill adjustment in the expense sheet, to review (B5).
typedef OpenBillAdjustment = Future<void> Function(BuildContext context, String itemId);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _day(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String _plural(int count, String noun) => '$count $noun${count == 1 ? '' : 's'}';

/// A card bill on Today (round 29, mockups B1 to B4,
/// `CardBill.dc.html`): the card as the wallet draws it, with the bill's
/// total and a badge. Tapping it, or the line under it, slides the sleeve
/// down from under the card with what the bill needs; tapping again folds
/// it away.
///
/// In a [BillStack], the cards [behind] it peek out below, and it can be
/// swiped left or right: it slides out that way, then tucks under the stack
/// as the next card comes up, and [onSwipe] puts it at the back.
class BillCard extends StatefulWidget {
  const BillCard({
    required this.bill,
    required this.onViewExpenses,
    this.onMarkPaid,
    this.onReviewAdjustment,
    this.onLooksGood,
    this.behind = const [],
    this.onSwipe,
    this.position = 0,
    super.key,
  });

  final TodayBill bill;
  final OpenBillExpenses onViewExpenses;

  /// Marks the bill as paid (owner, 9 Dec 2026); none, no button.
  final ValueChanged<TodayBill>? onMarkPaid;

  /// Paid more (B5): Review opens its adjustment, and Looks Good saves it.
  final OpenBillAdjustment? onReviewAdjustment;
  final ValueChanged<TodayBill>? onLooksGood;

  /// The bills waiting behind it, next first.
  final List<TodayBill> behind;

  /// Called once it has gone to the back, with -1 for left and 1 for right.
  final ValueChanged<int>? onSwipe;

  /// Its place in the stack, from 0.
  final int position;

  /// How much of each card behind shows below the one in front of it.
  static const peek = 10.0;

  static const viewExpensesKey = ValueKey('bill-view-expenses');
  static const hintKey = ValueKey('bill-hint');
  static const markPaidKey = ValueKey('bill-mark-paid');

  @override
  State<BillCard> createState() => _BillCardState();
}

class _BillCardState extends State<BillCard> with TickerProviderStateMixin {
  // Opening: the sleeve comes down in the first 640 ms (of 1060), and its
  // content comes in from 360 ms (owner, 8 Dec 2026). Folding it away is
  // quick, with no bounce.
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1060),
    reverseDuration: const Duration(milliseconds: 320),
  );
  bool _open = false;

  /// The swipe (owner, 9 Dec 2026). While dragged, the card follows the
  /// finger and the cards behind stay as they are. Past [_threshold] of the
  /// card's width, or let go past [_far] of it or with a flick, so a swipe
  /// can start anywhere on the card (owner, 31 Dec 2026), it goes to the back
  /// by itself, in one smooth movement: it
  /// carries on out a little, shrinking, until it is clear of the stack,
  /// then slides in behind it, while the next card comes forward and grows
  /// to the top place. Let go sooner, it slides back.
  double _dragX = 0;
  double _cardWidth = 1;
  bool _finishing = false;
  late final _return = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  Animation<double>? _returning;
  late final _toBack = AnimationController(vsync: this, duration: const Duration(milliseconds: 760));

  /// Where the card was when it began going to the back, in card widths,
  /// and to which side.
  double _from = 0;
  int _side = -1;

  static const _threshold = 0.78;

  /// As in `LoopdThrow`.
  static const _far = 0.35;
  static const _flickSpeed = 700.0;
  static const _flickWay = 40.0;

  @override
  void initState() {
    super.initState();
    _return.addListener(() {
      if (_returning case final returning?) setState(() => _dragX = returning.value);
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    _return.dispose();
    _toBack.dispose();
    super.dispose();
  }

  void _dragStart(DragStartDetails details) {
    if (!_finishing) _return.stop();
  }

  void _drag(DragUpdateDetails details) {
    if (_finishing) return;
    setState(() => _dragX += details.delta.dx);
    if (_dragX.abs() >= _threshold * _cardWidth) unawaited(_finish());
  }

  void _release(DragEndDetails details) {
    if (_finishing) return;
    final speed = details.primaryVelocity ?? 0;
    final flicked = _dragX.abs() > _flickWay && speed.abs() > _flickSpeed && speed.sign == _dragX.sign;
    if (flicked || _dragX.abs() > _far * _cardWidth) {
      unawaited(_finish());
      return;
    }
    _returning = Tween(begin: _dragX, end: 0.0).animate(CurvedAnimation(parent: _return, curve: Curves.easeOutCubic));
    unawaited(_return.forward(from: 0).orCancel.catchError((_) {}));
  }

  /// Sends the card to the back of the stack.
  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _return.stop();
    if (_dragX != 0) _side = _dragX.sign.toInt();
    _from = _dragX.abs() / _cardWidth;
    if (LoopdMotion.of(context).reduced) {
      widget.onSwipe?.call(_side);
      return;
    }
    if (_open) {
      _open = false;
      unawaited(_motion.reverse().orCancel.catchError((_) {}));
    }
    await _toBack.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) widget.onSwipe?.call(_side);
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (LoopdMotion.of(context).reduced) {
      _motion.value = _open ? 1 : 0;
    } else if (_open) {
      _motion.forward();
    } else {
      _motion.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = _Look.of(widget.bill, c);
    final card = _face(
      widget.bill,
      look,
      onTap: _toggle,
      label: '${look.label}. ${_open ? 'Hide the bill details' : 'Show the bill details'}',
    );
    // A third card waits, unseen, to take the second place.
    final behind = widget.behind.take(3).toList();
    final peeking = math.min(widget.behind.length, 2);
    final count = widget.behind.length + 1;
    return Semantics(
      container: true,
      label: count > 1 ? 'Card bill ${widget.position + 1} of $count' : null,
      customSemanticsActions: widget.onSwipe == null
          ? null
          : {const CustomSemanticsAction(label: 'Next card bill'): _finish},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              _cardWidth = box.maxWidth;
              return AnimatedBuilder(
                animation: Listenable.merge([_motion, _toBack]),
                builder: (context, _) => _stack(context, card, look, behind, peeking),
              );
            },
          ),

          Center(
            child: TextButton(
              key: BillCard.hintKey,
              onPressed: _toggle,
              style: TextButton.styleFrom(
                foregroundColor: c.textMuted,
                minimumSize: const Size(LoopdSize.minTouch, 36),
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
                textStyle: LoopdType.caption.copyWith(fontWeight: FontWeight.w700),
              ),
              child: Semantics(
                label: _open ? 'Hide the bill details' : 'Show the bill details',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _open ? 'Hide' : (count > 1 ? 'Tap for details · swipe for more' : 'Tap the card for details'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: LoopdMotion.of(context).reduced ? Duration.zero : const Duration(milliseconds: 520),
                      curve: const Cubic(0.22, 0.8, 0.24, 1),
                      child: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The card on top, the cards behind it and the sleeve, as the sleeve
  /// opens and the swipe goes.
  Widget _stack(BuildContext context, WalletCard card, _Look look, List<TodayBill> behind, int peeking) {
    final c = context.colors;
    final bill = widget.bill.bill;
    final opening = _motion.status != AnimationStatus.reverse;
    final t = _motion.value;
    // The sleeve's share of the way down, eased.
    final down = opening ? const Cubic(0.22, 0.8, 0.24, 1).transform(math.min(1, t / 0.6)) : Curves.easeIn.transform(t);

    // The swipe. Dragged, the card follows the finger. Going to the back,
    // [u] runs from 0 to 1: the card's way out and back in is one smooth
    // arc, furthest out about nine tenths of a card's width from the middle,
    // clear of the stack, and there it passes behind; it shrinks on the way out and
    // settles at the back place's size. The next card comes forward the
    // whole time.
    final w = _cardWidth;
    final n = widget.behind.length.toDouble();
    var x = _dragX;
    var angle = x / w * 0.1;
    var scaleX = 1.0;
    var scaleY = 1.0;
    var place = 0.0;
    var under = false;
    var rise = 0.0;
    if (_finishing) {
      final u = const Cubic(0.33, 0.6, 0.3, 1).transform(_toBack.value);
      // How far out the arc reaches: enough to clear the stack.
      final reach = math.max(0.35, 0.45 + 0.6 * (_threshold - _from) / _threshold);
      x = _side * w * (_from * (1 - u) + reach * math.sin(math.pi * u));
      angle = x / w * 0.1 * (1 - u);
      final dip = 0.2 * math.sin(math.pi * u);
      scaleX = _lerp(1, 1 - 0.06 * n, u) - dip;
      scaleY = 1 - dip;
      place = n * u;
      // It passes behind at the furthest point of the arc.
      under = u >= math.acos(math.min(1, _from / (reach * math.pi))) / math.pi;
      rise = u;
    }
    final swiped = Positioned(
      left: 0,
      right: 0,
      top: BillCard.peek * place * (1 - down),
      height: WalletCard.height,
      child: Opacity(
        opacity: _shade(place),
        child: Transform.translate(
          offset: Offset(x, 0),
          child: Transform.rotate(
            angle: angle,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
              child: _finishing ? IgnorePointer(child: ExcludeSemantics(child: card)) : card,
            ),
          ),
        ),
      ),
    );
    final stack = Stack(
      clipBehavior: Clip.none,
      children: [
        // Room for the cards behind to peek out while the sleeve is folded
        // away.
        SizedBox(height: WalletCard.height + peeking * BillCard.peek * (1 - down)),
        if (under) swiped,
        for (final (depth, next) in behind.indexed.toList().reversed)
          if (depth + 1 - rise case final at)
            Positioned(
              left: 0,
              right: 0,
              top: BillCard.peek * at * (1 - down),
              height: WalletCard.height,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: (_shade(at) * (1 - down)).clamp(0.0, 1.0),
                    child: Transform.scale(scaleX: 1 - 0.06 * at, child: _face(next, _Look.of(next, c))),
                  ),
                ),
              ),
            ),
        Padding(
          padding: EdgeInsets.only(top: WalletCard.height - 26 * down),
          child: ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: down,
              child: Opacity(
                opacity: down,
                child: _Sleeve(
                  bill: widget.bill,
                  look: look,
                  reveal: opening ? t : 1,
                  fade: opening ? 1 : down,
                  onMarkPaid: switch (widget.onMarkPaid) {
                    final mark? when widget.bill.state != TodayBillState.paidMore => () => mark(widget.bill),
                    _ => null,
                  },
                  onReview: switch ((widget.onReviewAdjustment, widget.bill.adjustment)) {
                    (final open?, final item?) => () => open(context, item.id),
                    _ => null,
                  },
                  onLooksGood: switch (widget.onLooksGood) {
                    final save? => () => save(widget.bill),
                    null => null,
                  },
                  onViewExpenses: () =>
                      widget.onViewExpenses(context, accountId: bill.card.id, from: bill.from, last: bill.lastDay),
                ),
              ),
            ),
          ),
        ),
        if (!under) swiped,
      ],
    );
    if (widget.onSwipe == null) return stack;
    return GestureDetector(
      onHorizontalDragStart: _dragStart,
      onHorizontalDragUpdate: _drag,
      onHorizontalDragEnd: _release,
      child: stack,
    );
  }
}

/// A bill's card: its badge, its dates and, when overdue, the stamp.
WalletCard _face(TodayBill bill, _Look look, {VoidCallback? onTap, String? label}) => WalletCard(
  item: WalletItem.bill(bill.bill.card, bill.bill.totalPaise),
  onTap: onTap,
  overlaps: false,
  badge: look.badge,
  tag: '${_day(bill.bill.from)} – ${_day(bill.bill.lastDay)}',
  stamp: bill.state == TodayBillState.overdue ? 'OVERDUE' : null,
  label: label,
);

/// How much a card shows at [place] in the stack: the top two in full, the
/// third faded, and any further one not at all.
double _shade(double place) => switch (place) {
  <= 1 => 1,
  <= 2 => 1 - 0.3 * (place - 1),
  _ => math.max(0, 0.7 * (3 - place)),
};

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// More than one card bill on Today (owner, 9 Dec 2026): one stack, like
/// the payments to confirm. Swiping the top card left or right sends it to
/// the back and brings the next one forward.
class BillStack extends StatefulWidget {
  const BillStack({
    required this.bills,
    required this.onViewExpenses,
    this.onMarkPaid,
    this.onReviewAdjustment,
    this.onLooksGood,
    super.key,
  });

  final List<TodayBill> bills;
  final OpenBillExpenses onViewExpenses;
  final ValueChanged<TodayBill>? onMarkPaid;
  final OpenBillAdjustment? onReviewAdjustment;
  final ValueChanged<TodayBill>? onLooksGood;

  @override
  State<BillStack> createState() => _BillStackState();
}

class _BillStackState extends State<BillStack> {
  /// The bills' keys, top first. It keeps its order when the bills are
  /// worked out again.
  List<String> _order = [];

  /// Bills have shown, so a swipe has been made.
  int _turns = 0;

  static String _key(TodayBill bill) => '${bill.bill.card.id}-${bill.bill.due}';

  @override
  void initState() {
    super.initState();
    _order = [for (final bill in widget.bills) _key(bill)];
  }

  @override
  void didUpdateWidget(BillStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keys = [for (final bill in widget.bills) _key(bill)];
    _order = [
      for (final key in _order)
        if (keys.contains(key)) key,
      for (final key in keys)
        if (!_order.contains(key)) key,
    ];
  }

  void _swiped(int _) => setState(() {
    _order = [..._order.skip(1), _order.first];
    _turns++;
  });

  @override
  Widget build(BuildContext context) {
    final byKey = {for (final bill in widget.bills) _key(bill): bill};
    final bills = [for (final key in _order) ?byKey[key]];
    if (bills.isEmpty) return const SizedBox.shrink();
    final top = bills.first;
    final many = bills.length > 1;
    return BillCard(
      // A new card each turn, so it comes forward with its sleeve folded.
      key: ValueKey('${_key(top)}-$_turns'),
      bill: top,
      onViewExpenses: widget.onViewExpenses,
      onMarkPaid: widget.onMarkPaid,
      onReviewAdjustment: widget.onReviewAdjustment,
      onLooksGood: widget.onLooksGood,
      behind: bills.skip(1).toList(),
      onSwipe: many ? _swiped : null,
      position: widget.bills.indexWhere((bill) => _key(bill) == _key(top)),
    );
  }
}

/// How one state looks: its badge, its sleeve's colours, icon and words.
class _Look {
  const _Look({
    required this.badge,
    required this.label,
    required this.title,
    required this.text,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.sub,
    required this.iconBackground,
    required this.iconForeground,
    this.gradient,
    this.border,
  });

  factory _Look.of(TodayBill today, LoopdColors c) {
    final TodayBill(:bill, :state) = today;
    final name = bill.card.nickname;
    final total = formatRupees(bill.totalPaise);
    final left = formatRupees(bill.leftPaise);
    String spoken(int paise) => '${formatRupees(paise).replaceAll('₹', '')} rupees';
    final plain = (background: c.surface, border: Border.all(color: c.line));
    return switch (state) {
      TodayBillState.dueTomorrow => _Look(
        badge: const WalletBadge(text: 'Due tomorrow', calendar: true),
        label: '$name bill due tomorrow, ${spoken(bill.totalPaise)}',
        title: 'Due tomorrow',
        text: '${_plural(bill.expenses, 'expense')} on $name, ${_day(bill.from)} to ${_day(bill.lastDay)}.',
        icon: Icons.calendar_today_rounded,
        background: plain.background,
        border: plain.border,
        foreground: c.textPrimary,
        sub: c.textMuted,
        iconBackground: c.creditCardTint,
        iconForeground: c.creditCard,
      ),
      TodayBillState.dueToday => _Look(
        badge: const WalletBadge(text: 'Due today', calendar: true, solid: true),
        label: '$name bill due today, ${spoken(bill.totalPaise)}',
        title: 'Due today',
        text: 'Pay $total in your bank or card app.',
        icon: Icons.calendar_today_rounded,
        background: c.creditCard,
        foreground: c.onAccent,
        sub: c.onAccent,
        iconBackground: const Color(0x40FFFFFF),
        iconForeground: c.onAccent,
      ),
      TodayBillState.overdue => _Look(
        badge: WalletBadge(text: 'Due ${_day(bill.payBy)}', calendar: true),
        label:
            '$name bill overdue by ${_plural(-today.daysLeft, 'day')}, '
            '${spoken(bill.leftPaise)} not paid',
        title: 'Overdue · ${_plural(-today.daysLeft, 'day')}',
        text: bill.paidPaise == 0
            ? 'No payment for this bill has come yet.'
            : 'You paid ${formatRupees(bill.paidPaise)} of $total. $left is still to pay.',
        icon: Icons.priority_high_rounded,
        background: c.overdueBottom,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.overdueTop, c.overdueBottom],
        ),
        border: Border.all(color: c.overdueLine, width: 1.5),
        foreground: c.overdueText,
        sub: c.overdueSub,
        iconBackground: c.danger,
        iconForeground: c.onAccent,
      ),
      // A card with a due date: the bill is made and waits to be paid
      // (round 39, D3).
      TodayBillState.billed => _Look(
        badge: WalletBadge(text: 'Due ${_day(bill.payBy)}', calendar: true, solid: true),
        label: '$name bill ready, ${spoken(bill.totalPaise)}, due ${_day(bill.payBy)}',
        title: 'Bill ready',
        text: 'Pay $total by ${_day(bill.payBy)}: ${_plural(today.daysLeft, 'day')} left.',
        icon: Icons.receipt_long_rounded,
        background: plain.background,
        border: plain.border,
        foreground: c.textPrimary,
        sub: c.textMuted,
        iconBackground: c.creditCardTint,
        iconForeground: c.creditCard,
      ),
      TodayBillState.paidMore => _Look(
        badge: WalletBadge(text: 'Check bill', solid: true, dot: c.review),
        label: '$name bill paid, ${spoken(bill.extraPaise)} more than your expenses, to confirm',
        title: 'Paid ${formatRupees(bill.extraPaise)} more than your expenses',
        text:
            'Usually GST, a fee or an expense Loopd didn’t see. Check your bill, then save it as a spend on '
            '$name.',
        icon: Icons.add_rounded,
        background: c.reviewTint,
        border: Border.all(color: c.review, width: 1.5),
        foreground: c.textPrimary,
        sub: c.textSecondary,
        iconBackground: c.review,
        iconForeground: c.onAccent,
      ),
      TodayBillState.partPaid => _Look(
        badge: WalletBadge(text: '$left to pay'),
        label: '$name bill, ${spoken(bill.leftPaise)} still to pay, ${_dueIn(today.daysLeft).toLowerCase()}',
        title: '$left still to pay',
        text: 'You paid less than your expenses. ${_dueIn(today.daysLeft)}.',
        icon: Icons.contrast_rounded,
        background: plain.background,
        border: plain.border,
        foreground: c.textPrimary,
        sub: c.textMuted,
        iconBackground: c.creditCardTint,
        iconForeground: c.creditCard,
      ),
    };
  }

  static String _dueIn(int days) => switch (days) {
    0 => 'Due today',
    1 => 'Due tomorrow',
    _ => 'Due in $days days',
  };

  final Widget badge;
  final String label;
  final String title;
  final String text;
  final IconData icon;
  final Color background;
  final Gradient? gradient;
  final BoxBorder? border;
  final Color foreground;
  final Color sub;
  final Color iconBackground;
  final Color iconForeground;
}

/// The sleeve under the card. It is outside the card, so its colour reads
/// the same on every card colour.
class _Sleeve extends StatelessWidget {
  const _Sleeve({
    required this.bill,
    required this.look,
    required this.reveal,
    required this.fade,
    required this.onViewExpenses,
    this.onMarkPaid,
    this.onReview,
    this.onLooksGood,
  });

  final TodayBill bill;
  final _Look look;

  /// How far opening has gone, 0 to 1; 1 while folding away.
  final double reveal;

  /// The content's opacity while folding away.
  final double fade;
  final VoidCallback onViewExpenses;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onReview;
  final VoidCallback? onLooksGood;

  @override
  Widget build(BuildContext context) {
    // From 360 ms of 1060: the words slide in from the left and View
    // expenses from the right (B1 to B3), or all of it pops in from the
    // centre and bounces (B4), like the Delete icon on a swiped ticket.
    final late = ((reveal * 1060 - 360) / 620).clamp(0.0, 1.0);
    final side = const Cubic(0.22, 0.8, 0.24, 1).transform(late);
    final sideFade = Curves.ease.transform(((reveal * 1060 - 360) / 420).clamp(0.0, 1.0));
    final more = bill.state == TodayBillState.paidMore;
    final pop = bill.state == TodayBillState.partPaid || more;
    final popAt = ((reveal * 1060 - 360) / 700).clamp(0.0, 1.0);
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: look.iconBackground, shape: BoxShape.circle),
          child: Icon(look.icon, size: 16, color: look.iconForeground),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                look.title,
                style: LoopdType.bodyStrong.copyWith(color: look.foreground, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(look.text, style: LoopdType.caption.copyWith(color: look.sub, height: 1.45)),
            ],
          ),
        ),
      ],
    );
    final link = TextButton(
      key: BillCard.viewExpensesKey,
      onPressed: onViewExpenses,
      style: TextButton.styleFrom(
        foregroundColor: look.foreground,
        minimumSize: const Size(LoopdSize.minTouch, 36),
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.xs),
        textStyle: LoopdType.small.copyWith(fontWeight: FontWeight.w800),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text('View expenses'), SizedBox(width: 4), Icon(Icons.chevron_right_rounded, size: 18)],
      ),
    );
    // Mark as paid (owner, 9 Dec 2026) is for a bill paid where Loopd
    // could not see it.
    Widget slideIn(Widget child, double from) => pop
        ? child
        : Opacity(
            opacity: sideFade * fade,
            child: Transform.translate(offset: Offset(from * (1 - side), 0), child: child),
          );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pop)
          head
        else
          Opacity(
            opacity: sideFade * fade,
            child: Transform.translate(offset: Offset(-40 * (1 - side), 0), child: head),
          ),
        if (bill.state == TodayBillState.partPaid) ...[const SizedBox(height: 12), _PaidTiles(bill.bill)],
        if (more) ...[
          const SizedBox(height: 12),
          _ExtraSum(bill.bill),
          if (bill.adjustment case final item?) ...[const SizedBox(height: 10), _AdjustmentRow(item, bill.bill)],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LoopdButton(label: 'Review', style: LoopdButtonStyle.outlined, tight: true, onTap: onReview),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LoopdButton(
                  label: 'Looks Good',
                  trailingIcon: Icons.check_rounded,
                  tight: true,
                  onTap: onLooksGood,
                ),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.xs),
        ] else if (onMarkPaid case final onMarkPaid?) ...[
          // View expenses and Mark as paid as two equal buttons (round 40,
          // P3, owner, 13 Dec 2026): a ticked circle had read as paid
          // already. Mark as paid is green, as for Save and Looks Good.
          const SizedBox(height: 14),
          slideIn(
            Row(
              children: [
                Expanded(
                  child: LoopdButton(
                    key: BillCard.viewExpensesKey,
                    label: 'View expenses',
                    style: LoopdButtonStyle.outlined,
                    accent: look.foreground.withValues(alpha: 0.35),
                    foreground: look.foreground,
                    tight: true,
                    onTap: onViewExpenses,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LoopdButton(key: BillCard.markPaidKey, label: 'Mark as paid', tight: true, onTap: onMarkPaid),
                ),
              ],
            ),
            40,
          ),
          const SizedBox(height: LoopdSpace.xs),
        ] else ...[
          const SizedBox(height: LoopdSpace.xs),
          Align(alignment: Alignment.centerRight, child: slideIn(link, 40)),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 38, LoopdSpace.lg, LoopdSpace.sm),
        decoration: BoxDecoration(
          color: look.background,
          gradient: look.gradient,
          border: look.border == null
              ? null
              : Border(left: look.border!.top, right: look.border!.top, bottom: look.border!.top),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        child: pop
            ? Opacity(
                opacity: math.min(1, popAt / 0.35) * fade,
                child: Transform.scale(scale: _bounce(popAt), child: content),
              )
            : content,
      ),
    );
  }

  /// The mockup's pop: from 0.3, past 1 and back, settling at 1.
  static double _bounce(double t) {
    const keys = [(0.0, 0.3), (0.35, 1.07), (0.55, 0.96), (0.72, 1.025), (0.86, 0.995), (1.0, 1.0)];
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (t <= t1) {
        final (t0, v0) = keys[i - 1];
        return v0 + (v1 - v0) * Curves.easeOut.transform((t - t0) / (t1 - t0));
      }
    }
    return 1;
  }
}

/// Paid, with the date, and Left to pay, in violet, with the due date (B4).
/// Paid − Expenses = Extra, the extra in orange (B5).
class _ExtraSum extends StatelessWidget {
  const _ExtraSum(this.bill);

  final CardBill bill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tile(String heading, int paise, {bool extra = false}) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: extra ? c.review : c.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: LoopdType.micro.copyWith(color: extra ? c.onAccent : c.textMuted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatRupees(paise),
                style: LoopdType.bodyStrong.copyWith(
                  color: extra ? c.onAccent : c.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Widget sign(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        style: LoopdType.title.copyWith(color: c.textMuted, fontWeight: FontWeight.w800),
      ),
    );
    final paid = bill.totalPaise + bill.extraPaise;
    String spoken(int paise) => '${formatRupees(paise).replaceAll('₹', '')} rupees';
    return Semantics(
      label:
          'Paid ${spoken(paid)}, minus your expenses ${spoken(bill.totalPaise)}, '
          'is ${spoken(bill.extraPaise)}',
      excludeSemantics: true,
      child: Row(
        children: [
          tile('Paid', paid),
          sign('−'),
          tile('Expenses', bill.totalPaise),
          sign('='),
          tile('Extra', bill.extraPaise, extra: true),
        ],
      ),
    );
  }
}

/// The spend that Looks Good would save, as a dashed row (B5).
class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow(this.item, this.bill);

  final InboxItem item;
  final CardBill bill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: LoopdDashedBorder(c.review, 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(color: Color(0xFFFBBF24), shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_rounded, size: 15, color: Color(0xFF0D0F14)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.payee ?? '${bill.card.nickname} card bill adjustment',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${item.categoryId == miscCategoryId ? 'Misc' : 'Bills'} · spent on ${bill.card.nickname} · '
                    '${_day(item.occurredAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.micro.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatRupees(item.amountPaise),
              style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaidTiles extends StatelessWidget {
  const _PaidTiles(this.bill);

  final CardBill bill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final due = bill.payBy;
    Widget tile({
      required Widget heading,
      required String amount,
      required String note,
      required Color background,
      Color? amountColour,
      Color? edge,
    }) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(LoopdSpace.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: edge == null ? null : Border.all(color: edge, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Scaled down rather than cut off on a narrow phone.
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: heading),
            const SizedBox(height: 4),
            Text(amount, style: LoopdType.amount.copyWith(color: amountColour ?? c.textPrimary, fontSize: 20)),
            const SizedBox(height: 4),
            Text(
              note,
              style: LoopdType.micro.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
    final headingStyle = LoopdType.micro.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.6);
    return Row(
      children: [
        tile(
          heading: Row(
            children: [
              Icon(Icons.check_rounded, size: 13, color: c.money),
              const SizedBox(width: 6),
              Text('PAID', style: headingStyle.copyWith(color: c.textMuted)),
            ],
          ),
          amount: formatRupees(bill.paidPaise),
          note: switch (bill.lastPaidAt) {
            final at? => 'on ${_day(at)}',
            null => 'so far',
          },
          background: c.surfaceRaised,
        ),
        const SizedBox(width: LoopdSpace.sm),
        tile(
          heading: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: c.creditCard, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text('LEFT TO PAY', style: headingStyle.copyWith(color: c.creditCard)),
            ],
          ),
          amount: formatRupees(bill.leftPaise),
          amountColour: c.creditCard,
          note: 'by ${_weekdays[due.weekday - 1]}, ${_day(due)}',
          background: c.creditCardTint,
          edge: c.creditCard,
        ),
      ],
    );
  }
}
