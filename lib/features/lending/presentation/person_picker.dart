import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/lending_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/platform/contact_picker.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// Who was picked: a person already in Dues has an [id]; a new name has
/// none.
typedef PickedPerson = ({String name, String? id});

/// Opens Pick a person (mockup `LendPicker.dc.html`, L8 and L8b). For a loan
/// it lists everyone, offers a typed name or the SMS name ([offered]) as
/// someone new, and keeps the contacts button. For money back it lists only
/// [people] who owe, and [said] is what the SMS called the sender. With
/// [debt] it is the same for money borrowed and paid back (round 48): who it
/// was borrowed from, or only the people the owner owes. A tap on a name
/// uses it.
Future<PickedPerson?> showPersonPicker(
  BuildContext context, {
  required bool lend,
  required List<LendingPerson> people,
  bool debt = false,
  String? chosen,
  String? offered,
  String? said,
}) => showLoopdSheet<PickedPerson>(
  context: context,
  builder: (_) => PersonPicker(lend: lend, debt: debt, people: people, chosen: chosen, offered: offered, said: said),
);

/// The inside of [showPersonPicker].
class PersonPicker extends ConsumerStatefulWidget {
  const PersonPicker({
    required this.lend,
    required this.people,
    this.debt = false,
    this.chosen,
    this.offered,
    this.said,
    super.key,
  });

  /// A new loan or borrowing, which can be anyone, new or not.
  final bool lend;

  /// Money borrowed or paid back, not lent or got back.
  final bool debt;
  final List<LendingPerson> people;

  /// The name picked now, ticked in the list.
  final String? chosen;
  final String? offered;
  final String? said;

  static const searchKey = ValueKey('person-search');
  static const contactKey = ValueKey('person-contact');
  static const newKey = ValueKey('person-new');

  @override
  ConsumerState<PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends ConsumerState<PersonPicker> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _use(String name, [String? id]) => Navigator.of(context).pop<PickedPerson>((name: name, id: id));

  /// A contact is used at once, as a new name or the person with that name.
  Future<void> _pickContact() async {
    FocusScope.of(context).unfocus();
    final name = await ref.read(contactPickerProvider).pickName();
    if (name == null || !mounted) return;
    _use(name, _known(name)?.id);
  }

  LendingPerson? _known(String name) =>
      widget.people.where((person) => person.name.toLowerCase() == name.trim().toLowerCase()).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (lend, debt) = (widget.lend, widget.debt);
    final (accent, tint) = debt ? (c.owe, c.oweTint) : (c.lending, c.lendingTint);
    final typed = _search.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final query = typed.toLowerCase();
    final shown = [
      for (final person in widget.people)
        if (query.isEmpty || person.name.toLowerCase().contains(query)) person,
    ];
    // A typed name, or with nothing typed the name in the SMS, as someone new.
    final fresh = lend ? (typed.isNotEmpty ? typed : widget.offered) : null;
    final isNew = fresh != null && _known(fresh) == null;
    final said = widget.said;
    final muted = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(switch ((lend, debt)) {
              (true, false) => 'Lent to',
              (true, true) => 'Borrowed from',
              (false, false) => 'Who paid you?',
              (false, true) => 'Who did you pay back?',
            }, style: LoopdType.title.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(height: LoopdSpace.xs),
          Text(
            lend
                ? 'One person for each ${debt ? 'borrowing' : 'loan'}.'
                : '${said == null ? '' : 'The SMS says $said. '}'
                      'Only people ${debt ? 'you owe' : 'who owe you'} are here.',
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(left: 14, right: LoopdSpace.xs),
            decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
            child: Row(
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      child: TextField(
                        key: PersonPicker.searchKey,
                        controller: _search,
                        textCapitalization: TextCapitalization.words,
                        style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                        decoration: InputDecoration.collapsed(
                          hintText: lend ? 'Type a name' : 'Find a name',
                          hintStyle: LoopdType.body.copyWith(color: c.textMuted),
                        ),
                        onSubmitted: (_) {
                          if (isNew) _use(fresh);
                        },
                      ),
                    ),
                  ),
                ),
                if (lend && ref.read(contactPickerProvider).isAvailable)
                  LoopdPressable(
                    key: PersonPicker.contactKey,
                    onTap: _pickContact,
                    label: 'Pick from contacts',
                    child: SizedBox.square(
                      dimension: LoopdSize.minTouch,
                      child: Icon(Icons.person_outline_rounded, color: accent),
                    ),
                  ),
              ],
            ),
          ),
          if (isNew) ...[
            const SizedBox(height: 14),
            LoopdPressable(
              key: PersonPicker.newKey,
              onTap: () => _use(fresh),
              label: 'Add $fresh',
              child: CustomPaint(
                painter: LoopdDashedBorder(accent, 18),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.fromLTRB(LoopdSpace.sm, LoopdSpace.sm, LoopdSpace.md, LoopdSpace.sm),
                  decoration: BoxDecoration(
                    color: fresh.toLowerCase() == widget.chosen?.toLowerCase() ? tint : null,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                        child: Icon(Icons.add_rounded, size: 20, color: accent),
                      ),
                      const SizedBox(width: LoopdSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add “$fresh”',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LoopdType.label.copyWith(color: c.textPrimary, fontSize: 15),
                            ),
                            Text(typed.isEmpty ? 'From the SMS · new in Dues' : 'New in Dues', style: muted),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: LoopdSpace.sm),
              child: Text(
                widget.people.isEmpty
                    ? (lend
                          ? 'Nobody in Dues yet.'
                          : debt
                          ? 'You owe nobody anything.'
                          : 'Nobody owes you anything.')
                    : 'No one by that name.',
                style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
              ),
            )
          else
            Semantics(
              container: true,
              label: lend
                  ? 'People'
                  : debt
                  ? 'People you owe'
                  : 'People who owe you',
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LoopdRadius.card),
                  border: Border.all(color: c.line),
                ),
                child: Column(
                  children: [
                    for (final (i, person) in shown.indexed) ...[
                      if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
                      _PersonTile(
                        person: person,
                        chosen: person.name.toLowerCase() == widget.chosen?.toLowerCase(),
                        onTap: () => _use(person.name, person.id),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: LoopdSpace.md),
          Text(
            lend
                ? 'Tap a name to use it.'
                : debt
                ? 'Tap a name to use it.'
                : 'Tap a name to use it. If nobody here paid you, close this and choose Not lending.',
            style: muted,
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.chosen, required this.onTap});

  final LendingPerson person;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (owes, owed) = (person.owedPaise > 0, person.youOwePaise > 0);
    final (state, tone) = owes
        ? ('Owes you ${formatRupees(person.owedPaise)}', c.lending)
        : owed
        ? ('You owe ${formatRupees(person.youOwePaise)}', c.owe)
        : ('Nothing owed', c.textMuted);
    final lit = owes || owed;
    return LoopdPressable(
      onTap: onTap,
      selected: chosen,
      pressedScale: 1,
      label: '${person.name}, ${state.toLowerCase()}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        color: chosen ? c.lendingTint : null,
        padding: const EdgeInsets.fromLTRB(10, LoopdSpace.sm, 14, LoopdSpace.sm),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: lit ? tone : c.surfaceRaised, shape: BoxShape.circle),
              child: Text(
                person.name.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: LoopdType.label.copyWith(color: lit ? c.onAccent : c.textSecondary, fontSize: 16),
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.label.copyWith(color: c.textPrimary, fontSize: 15),
                  ),
                  Text(
                    state,
                    style: LoopdType.caption.copyWith(color: tone, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: chosen ? c.lending : null,
                shape: BoxShape.circle,
                border: Border.all(color: chosen ? c.lending : c.line, width: 2),
              ),
              child: chosen ? Icon(Icons.check_rounded, size: 14, color: c.onAccent) : null,
            ),
          ],
        ),
      ),
    );
  }
}
