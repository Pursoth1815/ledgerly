import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'amount_input.dart';

/// One friend in a split bill, as the expense form keeps it until Save.
class SplitFriend {
  const SplitFriend({required this.name, required this.amountPaise, this.paidBackPaise = 0, this.savedPaise = 0});

  final String name;
  final int amountPaise;

  /// What they already paid back of a saved share: it can never go lower.
  final int paidBackPaise;

  /// Their share as it was saved, so Dues is not counted twice in the hint;
  /// 0 for someone new to this split.
  final int savedPaise;

  SplitFriend withAmount(int paise) =>
      SplitFriend(name: name, amountPaise: paise, paidBackPaise: paidBackPaise, savedPaise: savedPaise);
}

/// The friends a bill is split with, and whether it is split equally.
class SplitPlan {
  const SplitPlan(this.friends, {this.equal = true});

  final List<SplitFriend> friends;

  /// Equal shares, which follow the bill when its amount changes.
  final bool equal;

  bool get isEmpty => friends.isEmpty;
  int get friendsPaise => friends.fold(0, (sum, friend) => sum + friend.amountPaise);

  /// The owner's share of a bill of [billPaise]: what is left.
  int ownPaise(int billPaise) => billPaise - friendsPaise;

  /// [friends] with equal shares of [billPaise] in whole rupees, the owner
  /// taking what is left over; a friend who paid back more keeps that.
  static SplitPlan equally(int billPaise, List<SplitFriend> friends) {
    final people = friends.length + 1;
    final rupees = billPaise ~/ people ~/ 100 * 100;
    final each = rupees > 0 ? rupees : billPaise ~/ people;
    return SplitPlan([for (final friend in friends) friend.withAmount(math.max(each, friend.paidBackPaise))]);
  }

  /// The plan for a bill of [billPaise]: equal shares again when it is
  /// split equally; as it is when shares were changed by hand.
  SplitPlan forBill(int billPaise) => equal ? equally(billPaise, friends) : this;

  /// What is wrong with it for a bill of [billPaise], or null when it can
  /// be saved.
  String? problem(int billPaise) {
    for (final friend in friends) {
      if (friend.amountPaise <= 0) return 'Each friend’s share must be more than ₹0.';
      if (friend.amountPaise < friend.paidBackPaise) {
        return '${friend.name} paid back ${formatRupees(friend.paidBackPaise)}, so their share can’t be less.';
      }
    }
    if (friends.isNotEmpty && ownPaise(billPaise) <= 0) {
      return 'Your share must be more than ₹0. Take something off a friend’s share.';
    }
    return null;
  }
}

/// Opens Split (round 49, SP2, SP4 and SP6) for a bill of [billPaise]. [about]
/// says what was paid and how, such as "Saravana Bhavan · UPI · Primary
/// ••2210". [cardName] is set when it was paid by credit card, whose bill
/// still counts it whole. Returns the friends with their shares, an empty
/// plan when every friend was taken out, or null when closed.
Future<SplitPlan?> showSplitSheet(
  BuildContext context, {
  required int billPaise,
  required SplitPlan plan,
  required String about,
  String categoryName = '',
  String? cardName,
  bool saved = false,
}) => showLoopdSheet<SplitPlan>(
  context: context,
  tall: true,
  builder: (_) => SplitSheet(
    billPaise: billPaise,
    plan: plan,
    about: about,
    categoryName: categoryName,
    cardName: cardName,
    saved: saved,
  ),
);

/// The inside of [showSplitSheet]: the owner and each friend with their
/// share, Add someone, and what goes to spending and to Dues.
class SplitSheet extends ConsumerStatefulWidget {
  const SplitSheet({
    required this.billPaise,
    required this.plan,
    required this.about,
    this.categoryName = '',
    this.cardName,
    this.saved = false,
    super.key,
  });

  final int billPaise;
  final SplitPlan plan;
  final String about;
  final String categoryName;
  final String? cardName;

  /// A split that was saved before, opened to change it.
  final bool saved;

  static const addKey = ValueKey('split-add');
  static const equalKey = ValueKey('split-equal');
  static const useKey = ValueKey('split-use');
  static ValueKey<String> amountKey(String name) => ValueKey('split-amount-${name.toLowerCase()}');
  static ValueKey<String> removeKey(String name) => ValueKey('split-remove-${name.toLowerCase()}');
  static const nameKey = ValueKey('split-name');

  @override
  ConsumerState<SplitSheet> createState() => _SplitSheetState();
}

class _SplitSheetState extends ConsumerState<SplitSheet> {
  late List<SplitFriend> _friends = widget.plan.friends;
  late bool _equal = widget.plan.equal;
  final _fields = <String, TextEditingController>{};

  /// Who was changed by hand since equal shares, for the line on top.
  final _changed = <String>{};

  @override
  void initState() {
    super.initState();
    for (final friend in _friends) {
      _field(friend);
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(SplitFriend friend) =>
      _fields.putIfAbsent(friend.name.toLowerCase(), () => TextEditingController(text: _text(friend.amountPaise)));

  static String _text(int paise) => paise > 0 ? amountFieldText(paise) : '';

  /// Equal shares again, written into every field.
  void _equalise() => setState(() {
    _friends = SplitPlan.equally(widget.billPaise, _friends).friends;
    _equal = true;
    _changed.clear();
    for (final friend in _friends) {
      _field(friend).text = _text(friend.amountPaise);
    }
  });

  void _typed(SplitFriend friend, String text) => setState(() {
    final paise = parseRupees(text) ?? 0;
    _friends = [for (final other in _friends) other.name == friend.name ? other.withAmount(paise) : other];
    _equal = false;
    _changed.add(friend.name);
  });

  void _remove(SplitFriend friend) => setState(() {
    _friends = [
      for (final other in _friends)
        if (other.name != friend.name) other,
    ];
    _fields.remove(friend.name.toLowerCase())?.dispose();
    _changed.remove(friend.name);
    if (_equal) _equalise();
  });

  Future<void> _add() async {
    FocusScope.of(context).unfocus();
    final name = await showLoopdSheet<String>(
      context: context,
      builder: (_) => _AddSomeone(taken: {for (final friend in _friends) friend.name.toLowerCase()}),
    );
    if (name == null || !mounted) return;
    setState(() {
      _friends = [..._friends, SplitFriend(name: name, amountPaise: 0)];
      _field(_friends.last);
      if (_equal) {
        _equalise();
      } else {
        _changed.add(name);
      }
    });
  }

  /// What Dues will say between the owner and [friend] once this is saved.
  (String, Color) _hint(SplitFriend friend, LendingReport? report, LoopdColors c) {
    if (friend.paidBackPaise > 0) {
      return ('Paid you back ${formatRupees(friend.paidBackPaise)} · can’t go lower', c.money);
    }
    final person = report?.people.where((p) => p.name.toLowerCase() == friend.name.toLowerCase()).firstOrNull;
    final net = (person?.owedPaise ?? 0) - (person?.youOwePaise ?? 0);
    final after = net - friend.savedPaise + friend.amountPaise;
    if (after > 0) return ('Will owe you ${formatRupees(after)}', c.lending);
    if (after < 0) return ('You will owe ${friend.name} ${formatRupees(-after)}', c.owe);
    return ('Nothing owed either way', c.textMuted);
  }

  /// One line under the totals: what the card's bill counts, what is taken
  /// off what the owner owes, that Dues changes too, or that the whole bill
  /// is spending until it is paid back (owner, 20 Dec 2026).
  String? _note(LendingReport? report) {
    final bill = formatRupees(widget.billPaise);
    if (widget.cardName case final card?) {
      return '$card’s bill counts all $bill. What they pay you back comes off your spending.';
    }
    for (final friend in _friends) {
      final person = report?.people.where((p) => p.name.toLowerCase() == friend.name.toLowerCase()).firstOrNull;
      if (person != null && person.youOwePaise > 0 && friend.amountPaise > friend.savedPaise) {
        return '${formatRupees(friend.amountPaise - friend.savedPaise)} of it is taken off what you owe ${friend.name}.';
      }
    }
    if (widget.saved) {
      final paid = _friends.where((friend) => friend.paidBackPaise > 0).firstOrNull;
      return [
        'Changing a share changes it in Dues too.',
        if (paid != null) 'To take ${paid.name} out, first delete what ${paid.name} paid back, in Dues.',
      ].join(' ');
    }
    return 'All $bill is your spending until they pay you back.';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final report = ref.watch(lendingReportProvider).value;
    final plan = SplitPlan(_friends, equal: _equal);
    final own = plan.ownPaise(widget.billPaise);
    final problem = plan.problem(widget.billPaise);
    final note = _note(report);
    final howLabel = switch (_changed.length) {
      _ when _equal => 'Shared by ${_friends.length + 1}',
      1 => 'You changed ${_changed.single}’s share',
      _ => 'Shares changed',
    };
    final title = widget.saved ? 'Edit split' : 'Split ${formatRupees(widget.billPaise)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.saved ? '${widget.about} · ${formatRupees(widget.billPaise)}' : widget.about,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            LoopdRoundButton(
              icon: Icons.close_rounded,
              label: 'Close',
              size: 40,
              background: c.surfaceRaised,
              foreground: c.textPrimary,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: LoopdSpace.md),
        Expanded(
          child: ListView(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      howLabel,
                      style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_friends.isNotEmpty)
                    LoopdPressable(
                      key: SplitSheet.equalKey,
                      onTap: _equal ? null : _equalise,
                      selected: _equal,
                      label: _equal ? 'Split equally' : 'Split equally again',
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _equal ? c.moneyTint : null,
                          borderRadius: BorderRadius.circular(LoopdRadius.pill),
                          border: Border.all(color: _equal ? c.money : c.line),
                        ),
                        child: Text(
                          _equal ? 'Equally' : 'Split equally',
                          style: LoopdType.small.copyWith(
                            color: _equal ? c.money : c.textSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
                  border: Border.all(color: c.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _Row(
                      initial: 'Y',
                      name: 'You',
                      hint: 'Your share · what is left',
                      hintColour: c.money,
                      avatar: c.money,
                      amount: Container(
                        constraints: const BoxConstraints(minWidth: 96, minHeight: 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.line),
                        ),
                        child: Text(
                          formatRupees(math.max(own, 0)),
                          style: LoopdType.amount.copyWith(color: c.money, fontSize: 16),
                        ),
                      ),
                    ),
                    for (final friend in _friends) ...[
                      Divider(height: 1, thickness: 1, color: c.line),
                      () {
                        final (hint, colour) = _hint(friend, report, c);
                        return _Row(
                          initial: friend.name.characters.first.toUpperCase(),
                          name: friend.name,
                          hint: hint,
                          hintColour: colour,
                          avatar: c.lending,
                          amount: _AmountBox(
                            key: SplitSheet.amountKey(friend.name),
                            controller: _field(friend),
                            label: '${friend.name}’s share',
                            changed: _changed.contains(friend.name) && !_equal,
                            locked: friend.paidBackPaise > 0 && friend.amountPaise <= friend.paidBackPaise,
                            onChanged: (text) => _typed(friend, text),
                          ),
                          onRemove: friend.paidBackPaise > 0 ? null : () => _remove(friend),
                          removeKey: SplitSheet.removeKey(friend.name),
                        );
                      }(),
                    ],
                    Divider(height: 1, thickness: 1, color: c.line),
                    LoopdPressable(
                      key: SplitSheet.addKey,
                      onTap: _add,
                      pressedScale: 1,
                      label: 'Add someone, from Dues or a new name',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Row(
                          children: [
                            CustomPaint(
                              painter: LoopdDashedBorder(c.money, 20),
                              child: SizedBox.square(
                                dimension: 40,
                                child: Icon(Icons.add_rounded, size: 20, color: c.money),
                              ),
                            ),
                            const SizedBox(width: LoopdSpace.md),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Add someone', style: LoopdType.bodyStrong.copyWith(color: c.money)),
                                Text(
                                  'From Dues, or type a new name',
                                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_friends.isNotEmpty)
                _Totals(own: math.max(own, 0), lent: plan.friendsPaise, categoryName: widget.categoryName, note: note),
            ],
          ),
        ),
        if (problem != null) ...[
          const SizedBox(height: LoopdSpace.sm),
          LoopdErrorNote(problem),
          const SizedBox(height: LoopdSpace.sm),
        ],
        Divider(height: 1, thickness: 1, color: c.line),
        const SizedBox(height: 14),
        LoopdButton(
          key: SplitSheet.useKey,
          label: _friends.isEmpty
              ? (widget.saved || widget.plan.friends.isNotEmpty ? 'No split' : 'Done')
              : 'Use this split',
          onTap: problem == null ? () => Navigator.of(context).pop(plan) : null,
        ),
      ],
    );
  }
}

/// The owner or a friend: their initial, name, what Dues will say, and
/// their share.
class _Row extends StatelessWidget {
  const _Row({
    required this.initial,
    required this.name,
    required this.hint,
    required this.hintColour,
    required this.avatar,
    required this.amount,
    this.onRemove,
    this.removeKey,
  });

  final String initial;
  final String name;
  final String hint;
  final Color hintColour;
  final Color avatar;
  final Widget amount;
  final VoidCallback? onRemove;
  final Key? removeKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: avatar, shape: BoxShape.circle),
              child: Text(initial, style: LoopdType.bodyStrong.copyWith(color: c.onAccent)),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 1),
                Text(
                  hint,
                  style: LoopdType.caption.copyWith(color: hintColour, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: LoopdSpace.sm),
          amount,
          if (onRemove != null || removeKey != null)
            LoopdPressable(
              key: removeKey,
              onTap: onRemove,
              label: 'Take $name out',
              child: SizedBox.square(
                dimension: LoopdSize.minTouch,
                child: Icon(Icons.close_rounded, size: 18, color: onRemove == null ? c.line : c.textMuted),
              ),
            )
          else
            const SizedBox(width: 6),
        ],
      ),
    );
  }
}

/// A friend's share, typed in rupees.
class _AmountBox extends StatelessWidget {
  const _AmountBox({
    required this.controller,
    required this.label,
    required this.changed,
    required this.locked,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool changed;

  /// At what they paid back, the lowest it can be.
  final bool locked;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 104,
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: changed ? c.money : const Color(0x00000000), width: 2),
      ),
      child: Row(
        children: [
          Text('₹', style: LoopdType.bodyStrong.copyWith(color: c.textMuted)),
          const SizedBox(width: 2),
          Expanded(
            // Read out as "Arun’s share".
            child: Semantics(
              label: label,
              child: TextField(
                controller: controller,
                decoration: InputDecoration.collapsed(
                  hintText: '0',
                  hintStyle: LoopdType.amount.copyWith(color: c.textMuted, fontSize: 16),
                ),
                onChanged: onChanged,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [RupeeInputFormatter()],
                textAlign: TextAlign.right,
                style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 16),
              ),
            ),
          ),
          if (locked) ...[const SizedBox(width: 4), Icon(Icons.lock_outline_rounded, size: 14, color: c.textMuted)],
        ],
      ),
    );
  }
}

/// The owner's spending against what goes to Dues, as a bar and two
/// amounts, with one line under them.
class _Totals extends StatelessWidget {
  const _Totals({required this.own, required this.lent, required this.categoryName, this.note});

  final int own;
  final int lent;
  final String categoryName;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500);
    final total = own + lent;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: math.max(own, 1),
                      child: ColoredBox(color: c.money),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      flex: math.max(lent, 1),
                      child: ColoredBox(color: c.lending),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            label:
                '${formatRupees(own)} is your share, ${formatRupees(lent)} goes to Dues until paid back, '
                'of ${formatRupees(total)}',
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatRupees(own), style: LoopdType.bodyStrong.copyWith(color: c.money)),
                        Text(categoryName.isEmpty ? 'your share' : 'your share · $categoryName', style: small),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatRupees(lent), style: LoopdType.bodyStrong.copyWith(color: c.lending)),
                      Text('to Dues · until paid back', style: small),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: LoopdSpace.sm),
            Text(
              note!,
              style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );
  }
}

/// Add someone: a name typed, or someone already in Dues.
class _AddSomeone extends ConsumerStatefulWidget {
  const _AddSomeone({required this.taken});

  /// Names already in the split, in lower case.
  final Set<String> taken;

  @override
  ConsumerState<_AddSomeone> createState() => _AddSomeoneState();
}

class _AddSomeoneState extends ConsumerState<_AddSomeone> {
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _use(String name) => Navigator.of(context).pop(name);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final people = ref.watch(lendingReportProvider).value?.people ?? const <LendingPerson>[];
    final typed = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final query = typed.toLowerCase();
    final shown = [
      for (final person in people)
        if (!widget.taken.contains(person.name.toLowerCase()) &&
            (query.isEmpty || person.name.toLowerCase().contains(query)))
          person,
    ];
    final known = people.where((p) => p.name.toLowerCase() == query).firstOrNull;
    final fresh = typed.isNotEmpty && known == null && !widget.taken.contains(query);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Add someone', style: LoopdType.title.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'Their share goes to Dues. It is your spending until they pay you back.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
            child: TextField(
              key: SplitSheet.nameKey,
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
              decoration: InputDecoration.collapsed(
                hintText: 'Type a name',
                hintStyle: LoopdType.body.copyWith(color: c.textMuted),
              ),
              onSubmitted: (_) {
                if (fresh) _use(typed);
                if (known != null && !widget.taken.contains(query)) _use(known.name);
              },
            ),
          ),
          if (fresh) ...[
            const SizedBox(height: 14),
            LoopdDashedButton(label: 'Add $typed', color: c.lending, onTap: () => _use(typed)),
          ],
          if (shown.isNotEmpty) ...[
            const SizedBox(height: LoopdSpace.lg),
            Text(
              'In Dues',
              style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: LoopdSpace.sm),
            for (final person in shown)
              LoopdPressable(
                onTap: () => _use(person.name),
                pressedScale: 1,
                label: person.name,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.lendingTint, shape: BoxShape.circle),
                        child: Text(
                          person.name.characters.first.toUpperCase(),
                          style: LoopdType.bodyStrong.copyWith(color: c.lending),
                        ),
                      ),
                      const SizedBox(width: LoopdSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(person.name, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                            Text(
                              person.owedPaise > 0
                                  ? 'Owes you ${formatRupees(person.owedPaise)}'
                                  : person.youOwePaise > 0
                                  ? 'You owe ${formatRupees(person.youOwePaise)}'
                                  : 'Nothing owed',
                              style: LoopdType.caption.copyWith(
                                color: person.youOwePaise > 0 ? c.owe : c.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
