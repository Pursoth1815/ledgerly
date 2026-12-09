import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'account_look.dart';
import 'short_dates.dart';

/// One card in the wallet: a credit card, a bank account or Cash, with what
/// it spent this month.
class WalletItem {
  const WalletItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.bankLine,
    required this.digits,
    required this.spentPaise,
    required this.expenses,
    required this.share,
    this.account,
    this.nextDue,
    this.dueToday = false,
    this.dueTomorrow = false,
  });

  /// [card] as Today's bill card draws it (B1 to B4): the bill's total in
  /// place of this month's spending.
  factory WalletItem.bill(LedgerAccount card, int totalPaise) => WalletItem(
    id: card.id,
    kind: card.kind,
    name: card.nickname,
    bankLine: card.bankName ?? '',
    digits: card.last4 == null ? '' : '•••• ${card.last4}',
    spentPaise: totalPaise,
    expenses: 0,
    share: 0,
    account: card,
  );

  /// Credit cards first, then bank accounts, then Cash (mockup A1).
  static List<WalletItem> all({
    required List<LedgerAccount> cards,
    required List<LedgerAccount> banks,
    required SpendingReport month,
    required DateTime now,
  }) {
    final spent = month.byAccount;
    final total = month.totalPaise;
    final counts = <String, int>{};
    for (final entry in month.entries) {
      if (!entry.isRefund) counts[entry.accountId] = (counts[entry.accountId] ?? 0) + 1;
    }
    final today = DateTime(now.year, now.month, now.day);
    WalletItem item(String id, AccountKind kind, String name, String bank, String digits, {LedgerAccount? account}) {
      final paise = spent[id] ?? 0;
      final due = account?.nextBillDue(now);
      return WalletItem(
        id: id,
        kind: kind,
        name: name,
        bankLine: bank,
        digits: digits,
        spentPaise: paise,
        expenses: counts[id] ?? 0,
        share: total <= 0 ? 0 : paise / total,
        account: account,
        nextDue: due,
        dueToday: due != null && due == today,
        dueTomorrow: due != null && due == DateTime(today.year, today.month, today.day + 1),
      );
    }

    return [
      for (final a in cards)
        item(a.id, a.kind, a.nickname, a.bankName ?? '', a.last4 == null ? '' : '•••• ${a.last4}', account: a),
      for (final a in banks)
        item(a.id, a.kind, a.nickname, a.bankName ?? '', a.last4 == null ? '' : 'A/C •• ${a.last4}', account: a),
      item(SystemAccounts.cash, AccountKind.cash, 'Cash', 'Paid in cash', ''),
    ];
  }

  final String id;
  final AccountKind kind;
  final String name;
  final String bankLine;
  final String digits;
  final int spentPaise;
  final int expenses;

  /// Of this month's spending, 0 to 1.
  final double share;

  /// Null for Cash.
  final LedgerAccount? account;

  /// A credit card's next bill, when it has a due day.
  final DateTime? nextDue;

  /// Its billing date is today, or tomorrow: the badge says so instead of
  /// the date (owner, 9 Dec 2026).
  final bool dueToday;
  final bool dueTomorrow;

  /// "Due today", "Due tomorrow" or "Due 5 Dec"; null without a billing
  /// date.
  String? get dueText => switch (nextDue) {
    null => null,
    _ when dueToday => 'Due today',
    _ when dueTomorrow => 'Due tomorrow',
    final due => 'Due ${shortDay(due)}',
  };

  bool get isCard => kind == AccountKind.creditCard;
  bool get isBank => kind == AccountKind.bank;
  bool get isCash => kind == AccountKind.cash;

  /// Under the name: the bank. The due date is a badge under the amount
  /// (round 29, A1).
  String get subLine => bankLine;

  String get label =>
      '$name, ${formatRupees(spentPaise)} spent this month'
      '${nextDue == null ? '' : ', ${dueText!.replaceFirst('D', 'd')}'}';
}

/// A card in the stack. A credit card has a gold chip, tap-to-pay waves and
/// soft circles; a bank account a bank icon and a fading dot grid; Cash is
/// sky blue with a dashed edge (mockup `Wallet.dc.html`).
///
/// Today's bill card (B1 to B4) is the same card, with its own [badge],
/// [tag], [stamp] and [label].
class WalletCard extends StatelessWidget {
  const WalletCard({
    required this.item,
    required this.onTap,
    this.overlaps = true,
    this.badge,
    this.tag,
    this.stamp,
    this.label,
    super.key,
  });

  static const height = 176.0;
  static const radius = 22.0;

  final WalletItem item;
  final VoidCallback? onTap;

  /// Lies over the card above it, so it casts a soft shadow on it.
  final bool overlaps;

  /// Under the amount, in place of the due date.
  final Widget? badge;

  /// Bottom right, in place of "Credit card", such as "18 Nov – 17 Dec".
  final String? tag;

  /// Across the middle of the card, such as OVERDUE (B3).
  final String? stamp;

  /// What a screen reader says, in place of the item's own.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = item.isCash ? Color.alphaBlend(c.cashTint, c.background) : bankColour(item.account?.bankName, c);
    final fg = item.isCash ? c.textPrimary : const Color(0xFFFFFFFF);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: overlaps ? const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, -3))] : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (item.isCard) const RepaintBoundary(child: CustomPaint(painter: _CirclesPainter())),
            if (item.isBank) const RepaintBoundary(child: CustomPaint(painter: _DotGridPainter())),
            if (item.isCash) CustomPaint(painter: LoopdDashedBorder(c.cash, radius)),
            if (item.isCard)
              const Positioned(right: 18, top: 92, width: 24, height: 24, child: CustomPaint(painter: _WavesPainter())),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 12, LoopdSpace.lg, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _Lead(item: item),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LoopdType.heading.copyWith(color: fg),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subLine,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LoopdType.caption.copyWith(
                                    color: fg.withValues(alpha: 0.92),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: LoopdSpace.sm),
                          // Never more than about two fifths of the card, so the name
                          // always shows: scaled down on a small phone with
                          // large text.
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: width * 0.42),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topRight,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatRupees(item.spentPaise),
                                    style: LoopdType.amount.copyWith(color: fg, fontSize: 17),
                                  ),
                                  if (badge case final badge?) ...[
                                    const SizedBox(height: 4),
                                    badge,
                                  ] else if (item.nextDue case final due?) ...[
                                    const SizedBox(height: 4),
                                    WalletBadge(
                                      text: item.dueText ?? 'Due ${shortDay(due)}',
                                      calendar: true,
                                      colour: fg,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.digits,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.fade,
                              style: LoopdType.code.copyWith(
                                color: fg,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: LoopdSpace.sm),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: width * 0.5),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: item.isCash ? c.cash : const Color(0x38FFFFFF),
                                  borderRadius: BorderRadius.circular(LoopdRadius.pill),
                                ),
                                child: Text(
                                  tag ?? (item.isCard ? 'Credit card' : (item.isBank ? 'UPI' : 'Cash')),
                                  style: LoopdType.micro.copyWith(
                                    color: item.isCash ? c.onAccent : const Color(0xFFFFFFFF),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            if (stamp case final stamp?) Center(child: _Stamp(stamp)),
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      child: LoopdPressable(onTap: onTap, label: label ?? item.label, pressedScale: 0.985, child: card),
    );
  }
}

class _Lead extends StatelessWidget {
  const _Lead({required this.item});

  final WalletItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (item.isBank) {
      return Container(
        width: 38,
        height: 38,
        decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
        child: const Icon(Icons.account_balance_outlined, size: 20, color: Color(0xFFFFFFFF)),
      );
    }
    if (item.isCash) {
      return Container(
        width: 38,
        height: 30,
        decoration: BoxDecoration(color: c.cash, borderRadius: BorderRadius.circular(6)),
        child: Icon(Icons.payments_outlined, size: 19, color: c.onAccent),
      );
    }
    const line = Color(0x99785000);
    return Container(
      width: 38,
      height: 30,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: const Color(0xFFFCD34D), borderRadius: BorderRadius.circular(7)),
      child: const Stack(
        children: [
          Positioned(left: 0, right: 0, top: 14, height: 1.5, child: ColoredBox(color: line)),
          Positioned(left: 12, top: 0, bottom: 0, width: 1.5, child: ColoredBox(color: line)),
          Positioned(left: 24, top: 0, bottom: 0, width: 1.5, child: ColoredBox(color: line)),
        ],
      ),
    );
  }
}

/// Two large soft circles on the right of a credit card.
class _CirclesPainter extends CustomPainter {
  const _CirclesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.max(size.width / 350, size.height / 176);
    final dx = (size.width - 350 * scale) / 2;
    final dy = (size.height - 176 * scale) / 2;
    Offset at(double x, double y) => Offset(dx + x * scale, dy + y * scale);
    canvas
      ..drawCircle(at(292, 26), 112 * scale, Paint()..color = const Color(0x1CFFFFFF))
      ..drawCircle(at(352, 150), 104 * scale, Paint()..color = const Color(0x2B000000));
  }

  @override
  bool shouldRepaint(_CirclesPainter oldDelegate) => false;
}

/// A fine grid of dots on a bank account, fading in from the left.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  static const _gap = 11.0;
  static const _radius = 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    // The direction of the fade: 105 degrees, as in the mockup.
    const angle = 105 * math.pi / 180;
    final along = Offset(math.sin(angle), -math.cos(angle));
    final length = (size.width * along.dx).abs() + (size.height * along.dy).abs();
    final paint = Paint();
    for (var y = _gap / 2; y < size.height; y += _gap) {
      for (var x = _gap / 2; x < size.width; x += _gap) {
        final position = ((x - size.width / 2) * along.dx + (y - size.height / 2) * along.dy) / length + 0.5;
        final strength = ((position - 0.38) / 0.62).clamp(0.0, 1.0);
        if (strength == 0) continue;
        paint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.42 * strength);
        canvas.drawCircle(Offset(x, y), _radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => false;
}

/// The tap-to-pay waves on a credit card.
class _WavesPainter extends CustomPainter {
  const _WavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    final paint = Paint()
      ..color = const Color(0xD9FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * unit
      ..strokeCap = StrokeCap.round;
    for (final (x, top, bottom, radius) in const [
      (6.0, 8.0, 16.0, 6.0),
      (10.5, 5.5, 18.5, 10.0),
      (15.0, 3.0, 21.0, 14.0),
    ]) {
      final path = Path()
        ..moveTo(x * unit, top * unit)
        ..arcToPoint(Offset(x * unit, bottom * unit), radius: Radius.circular(radius * unit));
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) => false;
}

/// A small badge under a card's amount, such as "Due 5 Dec" with a
/// calendar (round 29, A1): white on a light wash, so it reads on every
/// card colour; or [solid], dark on white (B2).
class WalletBadge extends StatelessWidget {
  const WalletBadge({
    required this.text,
    this.calendar = false,
    this.solid = false,
    this.colour = const Color(0xFFFFFFFF),
    this.dot,
    super.key,
  });

  final String text;
  final bool calendar;
  final bool solid;
  final Color colour;

  /// A small dot before the words, such as orange for "Check bill" (B5).
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final fg = solid ? const Color(0xFF11141B) : colour;
    return ExcludeSemantics(
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
        decoration: BoxDecoration(
          color: solid ? const Color(0xFFFFFFFF) : colour.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (calendar) ...[Icon(Icons.calendar_today_rounded, size: 11, color: fg), const SizedBox(width: 4)],
            if (dot case final dot?) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              text,
              style: LoopdType.micro.copyWith(color: fg, fontWeight: FontWeight.w800, height: 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white stamp across the card, such as OVERDUE (B3): white reads on
/// every card colour.
class _Stamp extends StatelessWidget {
  const _Stamp(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: -8 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0x47000000),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFFFFFF), width: 2.5),
        ),
        child: Text(
          text,
          style: LoopdType.heading.copyWith(
            color: const Color(0xFFFFFFFF),
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
            height: 1.2,
          ),
        ),
      ),
    ),
  );
}
