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

/// One card in the wallet: a credit card, a bank account or Cash. A credit
/// card with a billing date shows what it spent on the bill running now; one
/// without, and Cash, what they spent this month. A bank account shows no
/// amount on its face (owner, 10 Dec 2026).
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
    this.spentFrom,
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

  /// The days [all] needs from the ledger: this calendar month, and any
  /// card's bill running now, which starts at most 31 days back and ends at
  /// most 31 days ahead. The end is not included.
  static ({DateTime from, DateTime to}) range(DateTime now) {
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);
    final back = DateTime(now.year, now.month, now.day - 31);
    final ahead = DateTime(now.year, now.month, now.day + 32);
    return (from: back.isBefore(monthStart) ? back : monthStart, to: ahead.isAfter(monthEnd) ? ahead : monthEnd);
  }

  /// Credit cards first, then bank accounts, then Cash (mockup A1).
  /// [spending] covers at least [range].
  static List<WalletItem> all({
    required List<LedgerAccount> cards,
    required List<LedgerAccount> banks,
    required SpendingReport spending,
    required DateTime now,
  }) {
    final month = monthOf(spending, now);
    final today = DateTime(now.year, now.month, now.day);
    WalletItem item(String id, AccountKind kind, String name, String bank, String digits, {LedgerAccount? account}) {
      final due = account?.nextBillDue(now);
      final start = account?.billStart(now);
      // A card on a bill counts that bill's days, billing date included;
      // the rest count this month.
      final period = start == null || due == null
          ? month
          : _between(spending, start, DateTime(due.year, due.month, due.day + 1));
      final own = period.only(id);
      final total = period.totalPaise;
      final paise = own.totalPaise;
      return WalletItem(
        id: id,
        kind: kind,
        name: name,
        bankLine: bank,
        digits: digits,
        spentPaise: paise,
        expenses: own.entries.where((e) => !e.isRefund).length,
        share: total <= 0 ? 0 : (paise / total).clamp(0, 1).toDouble(),
        account: account,
        nextDue: due,
        spentFrom: start,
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

  /// This calendar month's part of [spending], for the banner's total.
  static SpendingReport monthOf(SpendingReport spending, DateTime now) =>
      _between(spending, DateTime(now.year, now.month), DateTime(now.year, now.month + 1));

  /// The entries on the days from [from] up to, not including, [to].
  static SpendingReport _between(SpendingReport spending, DateTime from, DateTime to) {
    final (first, end) = (_localDate(from), _localDate(to));
    return SpendingReport([
      for (final e in spending.entries)
        if (e.localDate.compareTo(first) >= 0 && e.localDate.compareTo(end) < 0) e,
    ]);
  }

  static String _localDate(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  final String id;
  final AccountKind kind;
  final String name;
  final String bankLine;
  final String digits;
  final int spentPaise;
  final int expenses;

  /// Of all the spending in the same days, 0 to 1.
  final double share;

  /// Null for Cash.
  final LedgerAccount? account;

  /// A credit card's next bill, when it has a due day.
  final DateTime? nextDue;

  /// The first day of the bill running now: [spentPaise] counts from it.
  /// Null when the amount is this month's.
  final DateTime? spentFrom;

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

  /// "since 19 Nov" on a card's bill, or "this month".
  String get spentWhen => spentFrom == null ? 'this month' : 'since ${shortDay(spentFrom!)}';

  String get label => isBank
      ? '$name, bank account${digits.isEmpty ? '' : ' ending ${account!.last4}'}'
      : '$name, ${formatRupees(spentPaise)} spent $spentWhen'
            '${nextDue == null ? '' : ', ${dueText!.replaceFirst('D', 'd')}'}';
}

/// A card in the stack. A credit card has a gold chip, tap-to-pay waves and
/// soft circles; a bank account a bank icon and, in place of an amount, a
/// hologram seal at the heart of an engraved rosette, as on a banknote
/// (owner, 10 Dec 2026); Cash is sky blue with a dashed edge (mockup
/// `Wallet.dc.html`).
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

  /// The middle of a bank account's seal, from the card's top right.
  static const _sealRight = LoopdSpace.lg + _HoloSeal.size / 2;
  static const _sealTop = 12 + _HoloSeal.size / 2;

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
            if (item.isBank)
              const RepaintBoundary(
                child: CustomPaint(painter: _RosettePainter(centreFromTopRight: Offset(_sealRight, _sealTop))),
              ),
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
                          if (item.isBank)
                            _HoloSeal(ink: bg)
                          else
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
                                  tag ??
                                      (item.isCard
                                          ? (item.spentFrom == null
                                                ? 'Credit card'
                                                : 'Since ${shortDay(item.spentFrom!)}')
                                          : (item.isBank ? 'UPI' : 'Cash')),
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

/// The engraved rosette on a bank account: rings of fine waving lines, as
/// on a banknote, around the hologram seal, fading out towards the edge.
class _RosettePainter extends CustomPainter {
  const _RosettePainter({required this.centreFromTopRight});

  final Offset centreFromTopRight;

  /// Each band: its radius, how far its lines wave, how many waves, and how
  /// strong it is.
  static const _bands = [
    (radius: 40.0, wave: 5.0, waves: 10, alpha: 0.30),
    (radius: 66.0, wave: 8.0, waves: 16, alpha: 0.22),
    (radius: 96.0, wave: 10.0, waves: 22, alpha: 0.15),
    (radius: 128.0, wave: 12.0, waves: 28, alpha: 0.09),
  ];

  /// Lines per band, each turned a little from the last.
  static const _lines = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width - centreFromTopRight.dx, centreFromTopRight.dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..isAntiAlias = true;
    for (final band in _bands) {
      paint.color = const Color(0xFFFFFFFF).withValues(alpha: band.alpha);
      final steps = band.waves * 16;
      for (var line = 0; line < _lines; line++) {
        final turn = 2 * math.pi / band.waves * line / _lines;
        final path = Path();
        for (var i = 0; i <= steps; i++) {
          final angle = 2 * math.pi * i / steps;
          final r = band.radius + band.wave * math.sin(band.waves * angle + turn * band.waves);
          final point = centre + Offset(r * math.cos(angle), r * math.sin(angle));
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(path..close(), paint);
      }
    }
    // A plain ring between the bands.
    paint.color = const Color(0x2EFFFFFF);
    for (final r in const [52.0, 80.0, 111.0]) {
      canvas.drawCircle(centre, r, paint);
    }
  }

  @override
  bool shouldRepaint(_RosettePainter oldDelegate) => oldDelegate.centreFromTopRight != centreFromTopRight;
}

/// The hologram seal on a bank account, where a card shows its amount: a
/// round foil sticker in soft rainbow colours with a ₹ in the bank's own
/// colour, [ink]. Its colours read on every bank colour.
class _HoloSeal extends StatelessWidget {
  const _HoloSeal({required this.ink});

  static const size = 40.0;

  final Color ink;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xE6FFFFFF), width: 1.5),
        gradient: const SweepGradient(
          colors: [
            Color(0xFFFFD3EC),
            Color(0xFFD5E4FF),
            Color(0xFFCFFBEA),
            Color(0xFFFFF4C2),
            Color(0xFFE6D4FF),
            Color(0xFFFFD3EC),
          ],
          transform: GradientRotation(-math.pi / 3),
        ),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The light catching the foil, top left.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.45, -0.5),
                  radius: 0.7,
                  colors: [const Color(0xFFFFFFFF).withValues(alpha: 0.75), const Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
          Container(
            width: size - 10,
            height: size - 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ink.withValues(alpha: 0.35), width: 0.8),
            ),
          ),
          Text(
            '₹',
            style: LoopdType.heading.copyWith(color: ink, fontSize: 18, fontWeight: FontWeight.w800, height: 1),
          ),
        ],
      ),
    ),
  );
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
