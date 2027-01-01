import 'package:command_parser/command_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../domain/capture_answer.dart';
import '../domain/capture_reading.dart';
import 'decide_deck.dart';
import 'providers/capture_providers.dart';

/// Opens the capture sheet, reachable from every tab (round 44, A with B's
/// line: the tiles, then the line at the bottom).
///
/// The line is read on every keystroke by the offline assistant's rules
/// (`packages/command_parser`, never called AI), which show what they
/// understood as chips above it (mockups 12 and 12e). The button inside the
/// line closes the sheet and hands the draft to [onDraft], which opens its
/// form filled in: nothing is saved from the line itself. A question or a
/// summary is answered above the line from the owner's data (mockup 12c).
/// A text tool works on the text copied in another app, read only once a
/// tool is typed, and Copy result puts its result back (mockup 12d). A line
/// it doesn't understand shows examples to tap (mockup 12b). Choices such as
/// "dosa or biryani" are dealt as cards in place of the tiles, and Pick one
/// picks one (mockup 34).
///
/// [shortcuts] says what each shortcut opens and [onDraft] what each draft
/// opens. `app/` passes them in, because the forms belong to other features
/// (architecture rule 3). [onPaste] does the same for "Paste a bank
/// message". [line] is there already, such as words that were spoken.
Future<void> showCaptureSheet(
  BuildContext context, {
  required VoidCallback onPaste,
  Map<CaptureShortcut, VoidCallback> shortcuts = const {},
  ValueChanged<Command>? onDraft,
  String? line,
}) => showLoopdSheet<void>(
  context: context,
  builder: (_) => _CaptureSheet(shortcuts: shortcuts, onPaste: onPaste, onDraft: onDraft, line: line),
);

/// The shortcut tiles in the mockup's order, with Paste before [parked], the
/// wide one at the end (33). Without a callback, [parked] is not shown.
enum CaptureShortcut { expense, lent, trip, note, task, parked }

class _CaptureSheet extends ConsumerStatefulWidget {
  const _CaptureSheet({required this.shortcuts, required this.onPaste, required this.onDraft, required this.line});

  final Map<CaptureShortcut, VoidCallback> shortcuts;
  final VoidCallback onPaste;
  final ValueChanged<Command>? onDraft;
  final String? line;

  @override
  ConsumerState<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends ConsumerState<_CaptureSheet> {
  late final _input = TextEditingController(text: widget.line);

  /// The last answer shown, kept while the next one is worked out, so it
  /// doesn't flash away on every key.
  CaptureAnswer? _shown;

  /// Decide for me: the choices on the cards, and the answer once picked.
  final _deck = GlobalKey<DecideDeckState>();
  List<String> _choices = const [];
  int? _picked;
  bool _picking = false;

  /// What is above the line, and how high it was before the last key.
  final _above = GlobalKey();
  double? _aboveHeight;

  Future<void> _pick() async {
    // The keyboard makes room for the cards.
    FocusScope.of(context).unfocus();
    final picked = ref.read(decideRandomProvider).nextInt(_choices.length);
    setState(() => _picking = true);
    if (await _deck.currentState!.pick(picked) && mounted) {
      setState(() {
        _picked = picked;
        _picking = false;
      });
    }
  }

  /// The text copied in another app: null until a text tool asks for it,
  /// then read once, and again when Loopd comes back to the front, as the
  /// owner may have copied something new. Android shows its own notice
  /// when it is read.
  String? _copied;
  bool _askedCopied = false;
  late final AppLifecycleListener _lifecycle;

  void _readCopied() {
    _askedCopied = true;
    Clipboard.getData(Clipboard.kTextPlain).then((data) {
      if (mounted) setState(() => _copied = data?.text ?? '');
    });
  }

  /// Fills the line with [line], as if typed.
  void _fill(String line) => _input.value = TextEditingValue(
    text: line,
    selection: TextSelection.collapsed(offset: line.length),
  );

  @override
  void initState() {
    super.initState();
    _input.addListener(
      () => setState(() => _aboveHeight = (_above.currentContext?.findRenderObject() as RenderBox?)?.size.height),
    );
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_askedCopied) return;
        setState(() {
          _askedCopied = false;
          _copied = null;
        });
      },
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    void soon(String what, int phase) =>
        showLoopdToast(context, '$what is built in Phase $phase', kind: LoopdToastKind.info);
    final words = ref.watch(commandWordsProvider).value ?? const CommandWords();
    final now = ref.watch(captureClockProvider)();
    final command = parseCommand(_input.text, words, now: now);
    if (command is ToolCommand && !_askedCopied) _readCopied();
    final reading = command == null ? null : CaptureReading.of(command, words, now: now, copied: _copied);
    if (command is Question) {
      _shown = ref.watch(captureAnswerProvider(command)).value ?? _shown;
    } else {
      _shown = null;
    }
    final deciding = command is ChoiceCommand;
    if (!listEquals(_choices, deciding ? command.choices : const <String>[])) {
      _choices = deciding ? command.choices : const [];
      _picked = null;
      _picking = false;
    }
    final accent = reading == null ? null : toneColors(reading.tone, c).$1;
    final draft = reading?.draft;
    final onDraft = widget.onDraft;
    void open(VoidCallback? opens, String label, int phase) {
      if (opens == null) return soon(label, phase);
      Navigator.of(context).pop();
      opens();
    }

    final tiles = [
      for (final (shortcut, label, hint, tone, icon, phase) in [
        (CaptureShortcut.expense, 'Expense', 'UPI, card, cash', CaptureTone.money, Icons.currency_rupee_rounded, 2),
        (CaptureShortcut.lent, 'Lent', 'Money you gave', CaptureTone.lending, Icons.handshake_outlined, 4),
        (CaptureShortcut.trip, 'Trip', 'Ticket or plan', CaptureTone.travel, Icons.confirmation_number_outlined, 5),
        (CaptureShortcut.note, 'Note', 'Text or a list', CaptureTone.notes, Icons.sticky_note_2_outlined, 7),
        (CaptureShortcut.task, 'Task', 'With a reminder', CaptureTone.task, Icons.check_circle_outline_rounded, 7),
      ])
        _Tile(
          label: label,
          hint: hint,
          semantics: 'New $label',
          tone: tone,
          icon: icon,
          onTap: () => open(widget.shortcuts[shortcut], label, phase),
        ),
      _Tile(
        label: 'Paste',
        hint: 'Bank message',
        semantics: 'Paste a bank message',
        tone: CaptureTone.money,
        icon: Icons.content_paste_rounded,
        onTap: () => open(widget.onPaste, 'Paste', 3),
      ),
    ];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Add anything', style: LoopdType.title.copyWith(color: c.textPrimary)),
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
          KeyedSubtree(
            key: _above,
            child: deciding
                // The tiles fold away as the cards are dealt.
                ? TweenAnimationBuilder(
                    tween: Tween(begin: _aboveHeight, end: DecideDeck.height),
                    duration: LoopdMotion.of(context).standard,
                    curve: Curves.easeOut,
                    builder: (context, height, deck) => SizedBox(height: height, child: deck),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: DecideDeck(key: _deck, choices: _choices, picked: _picked),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 18),
                      for (var row = 0; row < tiles.length; row += 2) ...[
                        if (row > 0) const SizedBox(height: 10),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: tiles[row]),
                              const SizedBox(width: 10),
                              Expanded(child: tiles[row + 1]),
                            ],
                          ),
                        ),
                      ],
                      if (widget.shortcuts[CaptureShortcut.parked] case final parked?) ...[
                        const SizedBox(height: 10),
                        _Tile(
                          label: 'Parked here',
                          hint: 'Saves this place, so you can find it again',
                          semantics: 'Parked here',
                          tone: CaptureTone.parking,
                          icon: Icons.local_parking_rounded,
                          onTap: () => open(parked, 'Parked here', 13),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _Understood(
                        reading: reading,
                        answer: reading?.answer ?? _shown,
                        // Once a second word is typed; a half-typed first word keeps the
                        // hint.
                        notUnderstood: reading == null && _input.text.trim().contains(RegExp(r'\s')),
                        onExample: _fill,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 18),
          _LineBar(
            // Keeps the keyboard open while what is above it changes.
            key: const ValueKey('capture-line'),
            decide: deciding ? (picking: _picking, again: _picked != null) : null,
            controller: _input,
            // Ready to type on, unless the words already make sense.
            autofocus: widget.line != null && command == null,
            accent: accent,
            reading: reading,
            onGo: switch (reading?.copy) {
              _ when deciding => _picking ? null : _pick,
              final copy? => () async {
                await Clipboard.setData(ClipboardData(text: copy));
                if (!context.mounted) return;
                showLoopdToast(context, 'Result copied');
                Navigator.of(context).pop();
              },
              null when draft == null || onDraft == null => null,
              null => () {
                Navigator.of(context).pop();
                onDraft!(draft!);
              },
            },
          ),
        ],
      ),
    );
  }
}

/// A tone's colour and its tint.
(Color, Color) toneColors(CaptureTone tone, LoopdColors c) => switch (tone) {
  CaptureTone.money => (c.money, c.moneyTint),
  CaptureTone.card => (c.creditCard, c.creditCardTint),
  CaptureTone.cash => (c.cash, c.cashTint),
  CaptureTone.lending => (c.lending, c.lendingTint),
  CaptureTone.travel => (c.travel, c.travelTint),
  CaptureTone.task => (c.task, c.taskTint),
  CaptureTone.notes => (c.notes, c.notesTint),
  CaptureTone.wellbeing => (c.wellbeing, c.wellbeingTint),
  CaptureTone.parking => (c.parking, c.parkingTint),
};

/// What the line was read as, above it (mockups 12 to 12e): its chips and
/// a line under them, a question's answer, a text tool's result, examples
/// for a line it doesn't understand, or the hint.
class _Understood extends StatelessWidget {
  const _Understood({
    required this.reading,
    required this.answer,
    required this.notUnderstood,
    required this.onExample,
  });

  final CaptureReading? reading;
  final CaptureAnswer? answer;
  final bool notUnderstood;
  final ValueChanged<String> onExample;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reading = this.reading;
    final answer = this.answer;
    if (reading == null && notUnderstood) return _Examples(onPick: onExample);
    if (reading == null) {
      return Text(
        'Or type a payment, a loan, a task or a question.',
        style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reading.chips.isNotEmpty)
          Wrap(spacing: 6, runSpacing: 6, children: [for (final chip in reading.chips) ReadingChip(chip)]),
        if (answer != null) ...[if (reading.chips.isNotEmpty) const SizedBox(height: LoopdSpace.md), _Answer(answer)],
        if (reading.result case final result?) ...[
          if (reading.chips.isNotEmpty) const SizedBox(height: LoopdSpace.md),
          _Result(result),
        ],
        if (reading.line case final line?) ...[
          if (reading.chips.isNotEmpty || answer != null || reading.result != null)
            const SizedBox(height: LoopdSpace.md),
          Text(
            line,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
  }
}

/// A text tool's result (mockup 12d): "Result" over a raised card, a line
/// each. A long one shows its first lines; Copy result copies them all.
class _Result extends StatelessWidget {
  const _Result(this.lines);

  final List<String> lines;

  static const shown = 30;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600, height: 20 / 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Result', style: LoopdType.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in lines.take(shown)) ...[
                Text(line, style: style),
                const SizedBox(height: LoopdSpace.xs),
              ],
              if (lines.length > shown)
                Text(
                  'and ${lines.length - shown} more',
                  style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A line it doesn't understand (mockup 12b): examples in their module's
/// colour; tapping one fills the line.
class _Examples extends StatelessWidget {
  const _Examples({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Not sure what that is', style: LoopdType.heading.copyWith(color: c.textPrimary)),
        const SizedBox(height: 2),
        Text(
          'Try one of these. Tap one to fill it in.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            for (final (example, tone) in captureExamples)
              Semantics(
                button: true,
                label: example,
                excludeSemantics: true,
                onTap: () => onPick(example),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(example),
                  // 44 high to tap, 36 drawn.
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: c.surfaceRaised,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: c.line),
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          example,
                          style: LoopdType.small.copyWith(color: toneColors(tone, c).$1, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The one input, at the bottom of the sheet near the thumb (round 44), on
/// a raised pill whose border takes the colour of what was understood, with
/// the button inside it: "Add ₹250 →". The button is grey and does nothing
/// until there is a draft to open.
class _LineBar extends StatelessWidget {
  const _LineBar({
    required this.controller,
    required this.autofocus,
    required this.accent,
    required this.reading,
    required this.onGo,
    this.decide,
    super.key,
  });

  final TextEditingController controller;
  final bool autofocus;
  final Color? accent;
  final CaptureReading? reading;
  final VoidCallback? onGo;

  /// For Decide for me: the button says Pick one, shows dots while picking,
  /// then Again.
  final ({bool picking, bool again})? decide;

  static const goKey = ValueKey('capture-go');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onGo = this.onGo;
    final picking = decide?.picking ?? false;
    final again = decide?.again ?? false;
    final grey = onGo == null && !picking;
    final short = grey || picking ? null : (again ? 'Again' : reading?.short);
    final fill = grey ? c.line : (accent ?? c.line);
    final ink = grey ? c.textMuted : c.onAccent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.only(left: 18, right: 8),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: accent ?? c.line, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              style: LoopdType.body.copyWith(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
              cursorColor: c.textPrimary,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration.collapsed(
                hintText: 'spent 250 on lunch hdfc upi',
                hintStyle: LoopdType.body.copyWith(color: c.textMuted, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            enabled: onGo != null,
            label: picking ? 'Picking' : (grey ? 'Add' : (again ? 'Pick again' : reading?.button)),
            excludeSemantics: true,
            onTap: onGo,
            child: GestureDetector(
              key: goKey,
              behavior: HitTestBehavior.opaque,
              onTap: onGo,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 44,
                // One width for all three, so it doesn't jump.
                constraints: BoxConstraints(minWidth: decide == null ? 44 : 116),
                padding: EdgeInsets.symmetric(horizontal: short == null ? 0 : 14),
                decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  // The arrow points on from the words; Again's circle is in front.
                  spacing: 6,
                  children: [
                    if (again && !picking) Icon(Icons.refresh_rounded, size: 18, color: ink),
                    if (short != null)
                      Text(
                        short,
                        style: LoopdType.label.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    if (picking)
                      Icon(Icons.more_horiz_rounded, size: 28, color: ink)
                    else if (!again)
                      Icon(Icons.arrow_forward_rounded, size: 18, color: ink),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A question's answer: a big line and a small one, and for a summary its
/// rows on a card (mockup 12c).
class _Answer extends StatelessWidget {
  const _Answer(this.answer);

  final CaptureAnswer answer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  answer.big,
                  style: LoopdType.title.copyWith(
                    color: c.textPrimary,
                    fontSize: 24,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: LoopdSpace.xs),
                Text(
                  answer.small,
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
        if (answer.rows.isNotEmpty) ...[
          const SizedBox(height: LoopdSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
            child: ColoredBox(
              // Raised off the sheet, now that the answer is not in a box.
              color: c.surfaceRaised,
              child: Column(
                children: [
                  for (final (index, row) in answer.rows.indexed) ...[
                    if (index > 0) Divider(height: 1, thickness: 1, color: c.line),
                    _AnswerRow(row),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One of a summary's rows: a dot, a title over a line, and a figure.
class _AnswerRow extends StatelessWidget {
  const _AnswerRow(this.row);

  final CaptureAnswerRow row;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '${row.left}, ${row.sub}, ${row.right}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: toneColors(row.tone, c).$1, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.left, style: LoopdType.label.copyWith(color: c.textPrimary)),
                    const SizedBox(height: 1),
                    Text(
                      row.sub,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(row.right, style: LoopdType.amount.copyWith(color: c.textPrimary, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

/// AMOUNT ₹250: a small capital label and the value, in the module's colour
/// on its tint.
class ReadingChip extends StatelessWidget {
  const ReadingChip(this.chip, {super.key});

  final CaptureChip chip;

  @override
  Widget build(BuildContext context) {
    final (color, tint) = toneColors(chip.tone, context.colors);
    return Semantics(
      label: '${chip.label} ${chip.value}',
      excludeSemantics: true,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(15)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              chip.label.toUpperCase(),
              style: LoopdType.micro.copyWith(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                chip.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.small.copyWith(color: color, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the six tiles (round 44): tinted in its module's colour, with its
/// icon on a solid square, its name and what it is for.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.hint,
    required this.semantics,
    required this.tone,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String hint;
  final String semantics;
  final CaptureTone tone;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (color, tint) = toneColors(tone, c);
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(LoopdRadius.card)),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(LoopdRadius.tile)),
                child: Icon(icon, size: 20, color: c.onAccent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
