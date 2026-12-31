import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'lending_parts.dart';

const _gold = Color(0xFFFFD869);
const _sand = Color(0xFFD8CDB0);
const _back = Color(0xFF34D399);
const _backText = Color(0xFF6EE7B7);

/// A borrowing's pink, light enough for the black panel in both themes.
const _owe = Color(0xFFFF9EC4);
const _white = Color(0xFFFFFFFF);

/// Loans, or borrowings, with the same What for (38g): capitals and spaces
/// don't matter. One lent before every loan had a What for goes by its note.
class LoanReason {
  const LoanReason({required this.title, required this.entries, required this.amountPaise, required this.unpaidPaise});

  final String title;

  /// Newest first. All loans, or all borrowings.
  final List<LendingEntry> entries;
  final int amountPaise;

  /// Not paid back and not written off; the other side is not taken off.
  final int unpaidPaise;

  bool get borrowed => entries.first.kind == TransactionKind.borrow;
}

/// [person]'s loans and borrowings by what they were for, the most still to
/// come first.
List<LoanReason> loanReasons(LendingPerson person, Map<String, int> unpaid) {
  final groups = <(TransactionKind, String), List<LendingEntry>>{};
  for (final entry in person.entries.reversed) {
    if (!entry.opens) continue;
    final key = _reason(entry).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    groups.putIfAbsent((entry.kind, key), () => []).add(entry);
  }
  return [
    for (final entries in groups.values)
      LoanReason(
        title: _reason(entries.first),
        entries: entries,
        amountPaise: entries.fold(0, (sum, entry) => sum + entry.amountPaise),
        unpaidPaise: entries.fold(0, (sum, entry) => sum + (unpaid[entry.id] ?? 0)),
      ),
  ]..sort((a, b) => b.unpaidPaise.compareTo(a.unpaidPaise));
}

String _reason(LendingEntry entry) {
  final about = entry.about?.trim() ?? '';
  final note = entry.note?.trim() ?? '';
  return about.isNotEmpty
      ? about
      : note.isNotEmpty
      ? note
      : 'No reason saved';
}

/// What is left of each loan and borrowing in [entries], by its id, as paid
/// back or written off: the other side is not taken off.
Map<String, int> unpaidOf(List<LendingEntry> entries) {
  final byAccount = <String, int>{};
  for (final entry in entries) {
    for (final MapEntry(key: account, value: paise) in entry.shares.entries) {
      final change = entry.opens ? paise : -paise;
      byAccount.update(account, (sum) => sum + change, ifAbsent: () => change);
    }
  }
  return {
    for (final entry in entries)
      if (entry.opens) entry.id: byAccount[entry.shares.keys.single] ?? 0,
  };
}

/// Everything between the owner and [person] (38g and 38h): one line for
/// each reason in a black and gold panel, then what came back and what is
/// settled. A line opens to its times, and a tap on one edits it.
class LoanReasons extends StatefulWidget {
  const LoanReasons({required this.person, required this.now, required this.onEdit, super.key});

  final LendingPerson person;
  final DateTime now;
  final void Function(LendingEntry entry) onEdit;

  @override
  State<LoanReasons> createState() => _LoanReasonsState();
}

class _LoanReasonsState extends State<LoanReasons> {
  /// The line that is open; one at a time.
  Object? _open;

  void _toggle(Object line) => setState(() => _open = _open == line ? null : line);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final LoanReasons(:person, :now, :onEdit) = widget;
    final unpaid = unpaidOf(person.entries);
    // What is left once lent and borrowed are offset (round 48).
    final left = {
      for (final loan in [...person.open, ...person.debts]) loan.entry.id: loan.leftPaise,
    };
    final settledPerson = sideOf(person) == DueSide.settled;
    final reasons = loanReasons(person, unpaid);
    final open = [
      if (!settledPerson)
        for (final reason in reasons)
          if (reason.unpaidPaise > 0) reason,
    ];
    final settled = [
      for (final reason in reasons)
        if (settledPerson || reason.unpaidPaise == 0) reason,
    ];
    final writtenOff = {
      for (final entry in person.entries)
        if (entry.kind == TransactionKind.writeOff) ...entry.shares.keys,
    };
    (String, bool) status(LendingEntry entry) {
      final borrowed = entry.kind == TransactionKind.borrow;
      final (paid, net) = (unpaid[entry.id] ?? 0, left[entry.id] ?? 0);
      if (paid == 0) {
        final gone = writtenOff.contains(entry.shares.keys.single);
        return (
          gone
              ? 'Written off'
              : borrowed
              ? 'Paid back'
              : 'All back',
          true,
        );
      }
      // The other side covered it: that is not money back.
      if (settledPerson) return ('Settled', true);
      if (net == 0) return ('Taken off', true);
      if (net < entry.amountPaise) return ('${formatRupees(net)} left', false);
      return (borrowed ? 'To pay' : 'To come', false);
    }

    Widget times(List<LendingEntry> entries, {required bool dark}) => Column(
      children: [
        for (final entry in entries)
          _Time(
            entry: entry,
            now: now,
            status: entry.opens ? status(entry) : null,
            dark: dark,
            onTap: () => onEdit(entry),
          ),
      ],
    );
    List<LendingEntry> all(TransactionKind kind) => [
      for (final entry in person.entries.reversed)
        if (entry.kind == kind) entry,
    ];
    String when(List<LendingEntry> entries) {
      final last = lendingDay(entries.first.occurredAt, now: now);
      return entries.length == 1 ? last : '${entries.length} times · last $last';
    }

    int sum(List<LendingEntry> entries) => entries.fold(0, (sum, entry) => sum + entry.amountPaise);
    final settledEntries = [for (final reason in settled) ...reason.entries];
    final rows = [
      for (final (kind, title, icon, colour, tint) in [
        (TransactionKind.repayment, 'Came back', Icons.south_west_rounded, c.money, c.moneyTint),
        (TransactionKind.payBack, 'You paid back', Icons.north_east_rounded, c.owe, c.oweTint),
        (TransactionKind.writeOff, 'Written off', Icons.close_rounded, c.textSecondary, c.surfaceRaised),
      ])
        if (all(kind) case final entries when entries.isNotEmpty)
          (title, when(entries), icon, colour, tint, sum(entries), entries),
      if (settled.isNotEmpty)
        (
          'Settled',
          settled.map((reason) => reason.title).join(', '),
          Icons.check_rounded,
          c.money,
          c.moneyTint,
          sum(settledEntries),
          settledEntries,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (open.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text('What it was for', style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 17)),
          ),
          const SizedBox(height: LoopdSpace.md),
          _Panel(
            children: [
              for (final reason in open)
                _ReasonLine(
                  reason: reason,
                  when: when(reason.entries),
                  backPaise: _backOf(reason),
                  // Nothing is still owed on it: the other side covers it.
                  takenOff: reason.entries.every((entry) => (left[entry.id] ?? 0) == 0),
                  isOpen: (reason.borrowed, reason.title) == _open,
                  onTap: () => _toggle((reason.borrowed, reason.title)),
                  times: times(reason.entries, dark: true),
                ),
            ],
          ),
          const SizedBox(height: LoopdSpace.md),
        ],
        for (final (i, (title, sub, icon, colour, tint, paise, entries)) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _MoreLine(
            title: title,
            sub: sub,
            icon: icon,
            colour: colour,
            tint: tint,
            paise: paise,
            isOpen: _open == title,
            onTap: () => _toggle(title),
            times: times(entries, dark: false),
          ),
        ],
      ],
    );
  }

  /// Money that came back for [reason]; a write-off is not money back.
  int _backOf(LoanReason reason) {
    final ids = {for (final entry in reason.entries) entry.shares.keys.single};
    return widget.person.entries
        .where((entry) => entry.kind == TransactionKind.repayment || entry.kind == TransactionKind.payBack)
        .expand((entry) => entry.shares.entries)
        .where((share) => ids.contains(share.key))
        .fold(0, (sum, share) => sum + share.value);
  }
}

/// Black with a thin gold edge, as the UPI card, in both themes.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE9A6), Color(0xFFB77A12), Color(0xFFFFD869), Color(0xFF8A5A0B)],
        stops: [0, 0.34, 0.62, 1],
      ),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1A17), Color(0xFF090908)],
          stops: [0, 0.7],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: _gold.withValues(alpha: 0.18)),
            child,
          ],
        ],
      ),
    ),
  );
}

/// One reason: how often and how much came back in its ring, and what is left.
class _ReasonLine extends StatelessWidget {
  const _ReasonLine({
    required this.reason,
    required this.when,
    required this.backPaise,
    required this.takenOff,
    required this.isOpen,
    required this.onTap,
    required this.times,
  });

  final LoanReason reason;
  final String when;
  final int backPaise;
  final bool takenOff;
  final bool isOpen;
  final VoidCallback onTap;
  final Widget times;

  @override
  Widget build(BuildContext context) {
    final left = formatRupees(reason.unpaidPaise);
    final of = takenOff
        ? 'taken off'
        : reason.unpaidPaise < reason.amountPaise
        ? 'left of ${formatRupees(reason.amountPaise)}'
        : reason.borrowed
        ? 'nothing paid'
        : 'nothing back';
    final sub = reason.borrowed ? 'Borrowed · $when' : when;
    final small = LoopdType.caption.copyWith(color: _sand, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoopdPressable(
          onTap: onTap,
          pressedScale: 1,
          label: '${reason.title}, $sub, $left $of. ${isOpen ? 'Hide' : 'Show'}',
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 42,
                      child: CustomPaint(
                        painter: _RingPainter(backPaise / reason.amountPaise),
                        child: Center(
                          child: Text(
                            '${reason.entries.length}',
                            textScaler: TextScaler.noScaling,
                            style: LoopdType.label.copyWith(color: _white, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reason.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.bodyStrong.copyWith(color: _white, fontWeight: FontWeight.w800),
                          ),
                          Text(sub, style: small),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 136),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              left,
                              style: LoopdType.heading.copyWith(
                                color: reason.borrowed ? _owe : _gold,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(of, textAlign: TextAlign.end, style: small),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.sm),
                    _Chevron(isOpen: isOpen, colour: _gold),
                  ],
                ),
              ),
            ),
          ),
        ),
        _Opened(
          isOpen: isOpen,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: LoopdSpace.xs),
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(LoopdRadius.card),
            ),
            child: times,
          ),
        ),
      ],
    );
  }
}

/// Came back, You paid back, Written off or Settled: a slim line under the
/// panel that opens to its times.
class _MoreLine extends StatelessWidget {
  const _MoreLine({
    required this.title,
    required this.sub,
    required this.icon,
    required this.colour,
    required this.tint,
    required this.paise,
    required this.isOpen,
    required this.onTap,
    required this.times,
  });

  final String title;
  final String sub;
  final IconData icon;
  final Color colour;
  final Color tint;
  final int paise;
  final bool isOpen;
  final VoidCallback onTap;
  final Widget times;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoopdPressable(
            onTap: onTap,
            pressedScale: 1,
            label: '$title, $sub, ${formatRupees(paise)}. ${isOpen ? 'Hide' : 'Show'}',
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 58),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                      child: Icon(icon, size: 17, color: colour),
                    ),
                    const SizedBox(width: LoopdSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                          Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.sm),
                    Text(formatRupees(paise), style: LoopdType.bodyStrong.copyWith(color: colour)),
                    const SizedBox(width: LoopdSpace.sm),
                    _Chevron(isOpen: isOpen, colour: c.textMuted),
                  ],
                ),
              ),
            ),
          ),
          _Opened(
            isOpen: isOpen,
            child: Padding(
              padding: const EdgeInsets.only(bottom: LoopdSpace.sm),
              child: times,
            ),
          ),
        ],
      ),
    );
  }
}

/// One time money moved: its day, where from or into, and how it stands. A
/// tap edits it.
class _Time extends StatelessWidget {
  const _Time({required this.entry, required this.now, required this.status, required this.dark, required this.onTap});

  final LendingEntry entry;
  final DateTime now;

  /// How a loan or a borrowing stands, and whether it is done; null for
  /// money back and write-offs.
  final (String, bool)? status;

  /// On the black panel.
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatRupees(entry.amountPaise);
    final (title, way) = switch (entry.kind) {
      TransactionKind.loan => ('Lent $amount', 'from'),
      TransactionKind.repayment => ('Received $amount', 'into'),
      TransactionKind.borrow => ('Borrowed $amount', 'into'),
      TransactionKind.payBack => ('Paid back $amount', 'from'),
      _ => ('Wrote off $amount', ''),
    };
    final day = lendingDay(entry.occurredAt, now: now);
    final account = entry.account;
    // Its reason is on the line above, unless its line holds many reasons.
    final about = dark ? null : entry.about;
    final note = entry.note == null || (entry.about == null && dark) ? null : entry.note;
    final sub = [
      ?about,
      if (entry.splitOf != null) 'Split',
      if (account != null) accountLabel(account),
      // A correction is never hidden (proposal section 6).
      if (entry.isEdited) 'Edited',
      ?note,
    ].join(' · ');
    final (text, soft) = dark ? (_white, _sand) : (c.textPrimary, c.textSecondary);
    final done = status?.$2 ?? true;
    final colour = done
        ? (dark ? _backText : c.money)
        : entry.isDebtSide
        ? (dark ? _owe : c.owe)
        : (dark ? _gold : c.lending);
    return LoopdPressable(
      onTap: onTap,
      pressedScale: 1,
      label: [
        title,
        [
          ?entry.about,
          if (entry.splitOf != null) 'Split',
          day,
          if (account != null) '$way ${accountLabel(account)}',
          if (entry.isEdited) 'Edited',
        ].join(' · '),
        ?entry.note,
        ?status?.$1,
        'Edit',
      ].join('. '),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: entry.kind == TransactionKind.writeOff ? soft : (done && dark ? _back : colour),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day,
                        style: LoopdType.label.copyWith(color: text, fontWeight: FontWeight.w800),
                      ),
                      if (sub.isNotEmpty)
                        Text(
                          sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.caption.copyWith(color: soft, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amount,
                      style: LoopdType.label.copyWith(color: text, fontWeight: FontWeight.w800),
                    ),
                    if (status case (final status, _))
                      Text(
                        status,
                        style: LoopdType.caption.copyWith(color: colour, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron({required this.isOpen, required this.colour});

  final bool isOpen;
  final Color colour;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: isOpen ? 0.5 : 0,
    duration: LoopdMotion.of(context).standard,
    child: Icon(Icons.expand_more_rounded, size: 20, color: colour),
  );
}

/// Slides [child] open under its line.
class _Opened extends StatelessWidget {
  const _Opened({required this.isOpen, required this.child});

  final bool isOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: LoopdMotion.of(context).standard,
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: isOpen ? child : const SizedBox(width: double.infinity),
  );
}

/// How much came back, as a green ring.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.part);

  final double part;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: 17);
    canvas.drawOval(rect, ring..color = _gold.withValues(alpha: 0.3));
    if (part > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * math.min(part, 1), false, ring..color = _back);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.part != part;
}
