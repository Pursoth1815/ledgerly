import 'package:flutter/material.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'short_dates.dart';

/// Opens Billing date (mockup `BillDueDay.dc.html`, screen 4e) for [card], or
/// for a card still being added when null. Returns the chosen day, a null
/// day when cleared, or null when closed without saving.
Future<({int? day})?> showBillDueSheet(
  BuildContext context, {
  required LedgerAccount? card,
  required int? day,
  DateTime Function() clock = DateTime.now,
}) => showLoopdSheet<({int? day})>(
  context: context,
  builder: (_) => BillDueSheet(cardName: card?.nickname, day: day, clock: clock),
);

/// "5th of every month".
String billDueText(int day) => '${dayOrdinal(day)} of every month';

/// "5th".
String dayOrdinal(int day) {
  final suffix = switch (day) {
    11 || 12 || 13 => 'th',
    _ => switch (day % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    },
  };
  return '$day$suffix';
}

/// A day from 1 to 31, with the next due date it gives. A shorter month uses
/// its last day. The reminder on the due date comes with Phase 5.
class BillDueSheet extends StatefulWidget {
  const BillDueSheet({required this.cardName, required this.day, this.clock = DateTime.now, super.key});

  final String? cardName;
  final int? day;
  final DateTime Function() clock;

  @override
  State<BillDueSheet> createState() => _BillDueSheetState();
}

class _BillDueSheetState extends State<BillDueSheet> {
  late int? _day = widget.day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = LedgerAccount(
      id: '',
      kind: AccountKind.creditCard,
      nickname: '',
      isDefault: false,
      billDueDay: _day,
    ).nextBillDue(widget.clock());
    final whose = widget.cardName == null ? 'this card’s' : 'your ${widget.cardName}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('Billing date', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          'The day $whose bill is made every month. Its expenses are from the last billing date up to the day before this one.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1,
          children: [
            for (var day = 1; day <= 31; day++)
              Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: () => setState(() => _day = day),
                  selected: day == _day,
                  label: 'Day $day',
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: day == _day ? c.creditCard : c.surfaceRaised,
                      borderRadius: BorderRadius.circular(LoopdRadius.tile),
                    ),
                    child: Text(
                      '$day',
                      style: LoopdType.body.copyWith(
                        color: day == _day ? c.onAccent : c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: LoopdSpace.lg),
        Semantics(
          container: true,
          label: 'Next billing date ${next == null ? 'not set' : shortDay(next)}',
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
            decoration: BoxDecoration(color: c.creditCardTint, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                Expanded(
                  child: Text('Next billing date', style: LoopdType.label.copyWith(color: c.textSecondary)),
                ),
                Text(
                  next == null ? 'Not set' : shortDay(next),
                  style: LoopdType.bodyStrong.copyWith(color: c.creditCard, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.md),
        Text(
          'In a shorter month, Loopd uses its last day.',
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                child: LoopdButton(
                  label: 'Clear',
                  style: LoopdButtonStyle.outlined,
                  onTap: _day == null ? null : () => setState(() => _day = null),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Semantics(
                container: true,
                child: LoopdButton(label: 'Save', onTap: () => Navigator.of(context).pop((day: _day))),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The "Billing date" row on the Add card form and on a card's options.
class BillDueRow extends StatelessWidget {
  const BillDueRow({required this.day, required this.onTap, this.bordered = true, super.key});

  final int? day;
  final VoidCallback onTap;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = day == null ? 'Optional' : billDueText(day!);
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: 'Billing date, $value',
        pressedScale: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: bordered
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.line),
                )
              : null,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Billing date',
                  style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '$value ›',
                style: LoopdType.body.copyWith(
                  color: day == null ? c.textMuted : c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens Due date (round 39, D2, `CardDueDate.dc.html`) for [card], whose
/// billing date is [billingDay]. Returns the chosen days after the billing
/// date, null days when cleared, or null when closed without saving.
Future<({int? days})?> showBillPaySheet(
  BuildContext context, {
  required LedgerAccount card,
  required int billingDay,
  required int? days,
  DateTime Function() clock = DateTime.now,
}) => showLoopdSheet<({int? days})>(
  context: context,
  builder: (_) => BillPaySheet(cardName: card.nickname, billingDay: billingDay, days: days, clock: clock),
);

/// "18 days later".
String billPayText(int days) => days == 1 ? '1 day later' : '$days days later';

/// How many days after the billing date the bill is due, with − and +, and
/// the bill it gives (owner, 13 Dec 2026). Not set, a bill is due on its
/// billing date, as before.
class BillPaySheet extends StatefulWidget {
  const BillPaySheet({
    required this.cardName,
    required this.billingDay,
    required this.days,
    this.clock = DateTime.now,
    super.key,
  });

  final String cardName;
  final int billingDay;
  final int? days;
  final DateTime Function() clock;

  /// Where − and + start when no due date is set: many banks give 18 days.
  static const firstDays = 18;

  @override
  State<BillPaySheet> createState() => _BillPaySheetState();
}

class _BillPaySheetState extends State<BillPaySheet> {
  late int? _days = widget.days;

  void _step(int by) =>
      setState(() => _days = ((_days ?? BillPaySheet.firstDays) + by).clamp(1, LedgerAccount.mostPayDays));

  /// The bill the due date is shown for: the last one made, while its due
  /// date has not passed, else the next.
  ({DateTime from, DateTime last, DateTime payBy}) _bill() {
    final card = LedgerAccount(
      id: '',
      kind: AccountKind.creditCard,
      nickname: '',
      isDefault: false,
      billDueDay: widget.billingDay,
      billPayDays: _days,
    );
    final now = widget.clock();
    final today = DateTime(now.year, now.month, now.day);
    final lastMade = card.billStart(now)!;
    final billing = today.isAfter(lastMade) && !today.isAfter(card.payBy(lastMade)) ? lastMade : card.nextBillDue(now)!;
    return (
      from: card.billFrom(billing)!,
      last: DateTime(billing.year, billing.month, billing.day - 1),
      payBy: card.payBy(billing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bill = _bill();
    final days = _days;
    Widget stepButton(IconData icon, String label, int by, bool enabled) => Semantics(
      container: true,
      child: LoopdPressable(
        onTap: enabled ? () => _step(by) : null,
        label: label,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, size: 22, color: enabled ? c.textPrimary : c.textMuted),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('Due date', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          'When your ${widget.cardName} bill must be paid. Your bank’s statement shows it.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              stepButton(Icons.remove_rounded, 'One day fewer', -1, days == null || days > 1),
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: days == null ? 'Due date not set' : '${billPayText(days)} than the billing date',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        days == null ? '–' : '$days',
                        style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 28, height: 1.15),
                      ),
                      Text(
                        days == null ? 'not set' : 'days after the billing date',
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              stepButton(Icons.add_rounded, 'One day more', 1, days == null || days < LedgerAccount.mostPayDays),
            ],
          ),
        ),
        const SizedBox(height: LoopdSpace.md),
        Semantics(
          container: true,
          label: 'Bill of ${shortDay(bill.from)} to ${shortDay(bill.last)}, due ${shortDay(bill.payBy)}',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 12),
            decoration: BoxDecoration(color: c.creditCardTint, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Bill of ${shortDay(bill.from)} – ${shortDay(bill.last)}',
                        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      'made ${shortDay(bill.last)}',
                      style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text('Due', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                    ),
                    Text(
                      shortDay(bill.payBy),
                      style: LoopdType.heading.copyWith(color: c.creditCard, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.md),
        Text(
          days == null
              ? 'Not set: the bill is due on its billing date and overdue from the day after.'
              : 'Overdue from the day after the due date. Loopd reminds you at 11:30 am on it.',
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                child: LoopdButton(
                  label: 'Clear',
                  style: LoopdButtonStyle.outlined,
                  onTap: days == null ? null : () => setState(() => _days = null),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Semantics(
                container: true,
                child: LoopdButton(label: 'Save', onTap: () => Navigator.of(context).pop((days: _days))),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The "Due date" row on a card's options, under Billing date.
class BillPayRow extends StatelessWidget {
  const BillPayRow({required this.days, required this.onTap, super.key});

  final int? days;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = days == null ? 'Not set' : billPayText(days!);
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: 'Due date, $value',
        pressedScale: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Due date',
                  style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '$value ›',
                style: LoopdType.body.copyWith(
                  color: days == null ? c.textMuted : c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
