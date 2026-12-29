import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'expense_sheet.dart' show ExpenseDone, showDoneToast;
import 'form_parts.dart';
import 'providers/expense_providers.dart';
import 'shop_page.dart' show ShopTile;
import 'spending_parts.dart' show categoryLook;
import 'spending_period.dart' show monthNames;

/// The name a purchase shows: its shop, or its category.
String purchaseName(SpendingEntry purchase, LedgerCategory category) => switch (purchase.merchant?.trim()) {
  final name? when name.isNotEmpty => name,
  _ => category.name,
};

String _day(DateTime at) => '${at.day} ${monthNames[at.month - 1].substring(0, 3)}';

/// Opens Add refund for [item], money back onto a card from the Review
/// Inbox (30f; owner, 29 Dec 2026). A toast says what was done, with Undo.
Future<void> showRefundPickSheet(BuildContext context, InboxItem item) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final ledger = container.read(ledgerEngineProvider);
  final inbox = container.read(captureInboxEngineProvider);
  final account = await ledger.getAccount(item.accountId!);
  final purchases = await inbox.refundPurchases(item);
  if (!context.mounted) return;
  final done = await showLoopdSheet<ExpenseDone>(
    context: context,
    builder: (_) => RefundPickSheet(item: item, account: account, purchases: purchases),
  );
  if (done != null && context.mounted) showDoneToast(context, ledger, done);
}

/// "Which purchase was it?": three of the purchases it can be for, five more
/// with each Show more, and Not in Loopd, which only takes it off the card's
/// bill. One with the same amount is chosen already when there is only one.
class RefundPickSheet extends ConsumerStatefulWidget {
  const RefundPickSheet({required this.item, required this.account, required this.purchases, super.key});

  final InboxItem item;
  final LedgerAccount? account;

  /// The likeliest first.
  final List<SpendingEntry> purchases;

  @override
  ConsumerState<RefundPickSheet> createState() => _RefundPickSheetState();
}

class _RefundPickSheetState extends ConsumerState<RefundPickSheet> {
  /// The chosen row: a purchase's id, or [_notInLoopd].
  String? _chosen;
  int _shown = 3;
  bool _saving = false;
  String? _error;

  static const _notInLoopd = '';

  bool _isSame(SpendingEntry e) => e.amountPaise == widget.item.amountPaise;

  @override
  void initState() {
    super.initState();
    final same = widget.purchases.where(_isSame).toList();
    if (same.length == 1) _chosen = same.single.id;
  }

  String get _card => widget.account?.nickname ?? 'the card';

  Future<void> _run(Future<ExpenseDone> Function(CaptureInboxEngine inbox) work) async {
    setState(() => _saving = true);
    try {
      final done = await work(ref.read(captureInboxEngineProvider));
      if (mounted) Navigator.of(context).pop(done);
    } on InboxException {
      _fail('This one was already dealt with.');
    } on LedgerException {
      _fail('Could not add it to that purchase. Pick another one.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  Future<void> _save(String name) => _run((inbox) async {
    final item = widget.item;
    final off = _chosen == _notInLoopd;
    final amount = formatRupees(item.amountPaise);
    final id = await inbox.confirmRefund(item.id, purchaseId: off ? null : _chosen);
    return ExpenseDone(
      id: id,
      revision: 1,
      message: off ? '$amount off $_card’s bill' : 'Refund of $amount · $name',
      undoneMessage: 'Back in the Review Inbox',
      undo: () => inbox.undoConfirm(item.id),
    );
  });

  Future<void> _dismiss() => _run((inbox) async {
    final item = widget.item;
    await inbox.dismiss(item.id);
    return ExpenseDone(
      id: item.transactionId,
      revision: 0,
      message: 'Dismissed · nothing saved',
      undoneMessage: 'Back in the Review Inbox',
      undo: () => inbox.restore(item.id),
    );
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final item = widget.item;
    final account = widget.account;
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final made = account?.billMadeAfter(item.occurredAt);
    final amount = formatRupees(item.amountPaise);
    String nameOf(SpendingEntry e) => purchaseName(e, categoryLook(e.categoryId, categories));
    final chosen = widget.purchases.where((e) => e.id == _chosen).firstOrNull;
    final rows = <Widget>[
      for (final e in widget.purchases.take(_shown))
        _Row(
          tile: ShopTile(name: nameOf(e), colour: categoryLook(e.categoryId, categories).colour, size: 38),
          title: nameOf(e),
          sub: '${_day(e.occurredAt.toLocal())}${_isSame(e) ? ' · same amount' : ''}',
          marked: _isSame(e),
          amount: formatRupees(e.amountPaise),
          chosen: _chosen == e.id,
          onTap: _saving ? null : () => _pick(e.id),
        ),
      if (widget.purchases.length > _shown)
        LoopdPressable(
          onTap: () => setState(() => _shown += 5),
          label: 'Show more purchases',
          pressedScale: 1,
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Show more',
                  style: LoopdType.small.copyWith(color: c.money, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: LoopdSpace.xs),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: c.money),
              ],
            ),
          ),
        ),
      _Row(
        tile: CustomPaint(
          painter: LoopdDashedBorder(c.textMuted, 12),
          child: SizedBox.square(
            dimension: 38,
            child: Icon(Icons.indeterminate_check_box_outlined, size: 19, color: c.textSecondary),
          ),
        ),
        title: 'Not in Loopd',
        sub: 'Only take it off the bill',
        chosen: _chosen == _notInLoopd,
        onTap: _saving ? null : () => _pick(_notInLoopd),
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RefundHead(title: 'Add refund', account: account, at: item.occurredAt, amountPaise: item.amountPaise),
        if (made != null) ...[
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'Comes off the bill made on ${_day(made)}',
            textAlign: TextAlign.center,
            style: LoopdType.small.copyWith(color: c.money, fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: 18),
        const FormSectionTitle('Which purchase was it?'),
        const SizedBox(height: 10),
        Flexible(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
              border: Border.all(color: c.line),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
                    row,
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_error != null) ...[const SizedBox(height: LoopdSpace.md), LoopdErrorNote(_error!)],
        const SizedBox(height: 18),
        Semantics(
          container: true,
          child: LoopdButton(
            label: 'Save refund $amount',
            onTap: _chosen == null || _saving ? null : () => _save(chosen == null ? '' : nameOf(chosen)),
          ),
        ),
        const SizedBox(height: LoopdSpace.sm),
        LoopdPressable(
          onTap: _saving ? null : _dismiss,
          label: 'Dismiss, save nothing',
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                'Dismiss',
                style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _pick(String id) => setState(() {
    _chosen = id;
    _error = null;
  });
}

/// The title, where the money came back to and when, and the amount.
class _RefundHead extends StatelessWidget {
  const _RefundHead({required this.title, required this.account, required this.at, required this.amountPaise});

  final String title;
  final LedgerAccount? account;
  final DateTime at;
  final int amountPaise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = [account?.nickname ?? 'the card', if (account?.last4 case final last4?) '••$last4'].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.xs),
        Text(
          'Came back to $card · ${_day(at)}',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 14),
        Text(
          'Amount',
          textAlign: TextAlign.center,
          style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '₹',
                style: TextStyle(color: c.money),
              ),
              TextSpan(text: formatRupees(amountPaise).substring(1)),
            ],
          ),
          textAlign: TextAlign.center,
          style: LoopdType.amountLarge.copyWith(color: c.textPrimary, fontSize: 42),
        ),
      ],
    );
  }
}

/// One purchase to choose, or Not in Loopd.
class _Row extends StatelessWidget {
  const _Row({
    required this.tile,
    required this.title,
    required this.sub,
    required this.chosen,
    required this.onTap,
    this.amount,
    this.marked = false,
  });

  final Widget tile;
  final String title;
  final String sub;
  final String? amount;
  final bool chosen;

  /// The same amount: its line is green.
  final bool marked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    return LoopdPressable(
      onTap: onTap,
      selected: chosen,
      label: [title, sub, ?amount].join(', '),
      pressedScale: 1,
      child: AnimatedContainer(
        duration: motion.quick,
        color: chosen ? c.moneyTint : const Color(0x00000000),
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            tile,
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                  Text(
                    sub,
                    style: LoopdType.caption.copyWith(
                      color: marked ? c.money : c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.sm),
            if (amount != null) Text(amount!, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 15)),
            const SizedBox(width: LoopdSpace.md),
            AnimatedContainer(
              duration: motion.quick,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: chosen ? c.money : c.textMuted, width: chosen ? 7 : 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a refund saved as Not in Loopd, from Money or the card's bill: what
/// it is, and Delete, with Undo.
Future<void> showBillCreditSheet(BuildContext context, SpendingEntry entry) async {
  final ledger = ProviderScope.containerOf(context, listen: false).read(ledgerEngineProvider);
  final account = await ledger.getAccount(entry.accountId);
  if (!context.mounted) return;
  final sure = await showLoopdSheet<bool>(
    context: context,
    builder: (_) => BillCreditSheet(entry: entry, account: account),
  );
  if (sure != true) return;
  final revision = await ledger.delete(entry.id);
  if (!context.mounted) return;
  final amount = formatRupees(entry.amountPaise);
  showDoneToast(
    context,
    ledger,
    ExpenseDone(id: entry.id, revision: revision, message: 'Deleted $amount', undoneMessage: 'Brought back $amount'),
  );
}

class BillCreditSheet extends StatelessWidget {
  const BillCreditSheet({required this.entry, required this.account, super.key});

  final SpendingEntry entry;
  final LedgerAccount? account;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final at = entry.occurredAt.toLocal();
    final made = account?.billMadeAfter(at);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RefundHead(title: 'Refund', account: account, at: at, amountPaise: entry.amountPaise),
        const SizedBox(height: LoopdSpace.xs),
        Text(
          'Its purchase is not in Loopd, so it only comes off the '
          '${made == null ? 'card’s bill' : 'bill made on ${_day(made)}'}.',
          textAlign: TextAlign.center,
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.xl),
        Semantics(
          container: true,
          child: LoopdButton(
            label: 'Delete refund',
            style: LoopdButtonStyle.danger,
            onTap: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}
