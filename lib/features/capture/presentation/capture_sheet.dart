import 'package:command_parser/command_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../domain/capture_answer.dart';
import '../domain/capture_reading.dart';
import 'providers/capture_providers.dart';

/// Opens the capture sheet, reachable from every tab (round 44, A with B's
/// line: six tiles, then the line at the bottom).
///
/// The line is read on every keystroke by the offline assistant's rules
/// (`packages/command_parser`, never called AI), which show what they
/// understood as chips above it (mockups 12 and 12e). The button inside the
/// line closes the sheet and hands the draft to [onDraft], which opens its
/// form filled in: nothing is saved from the line itself. A question or a
/// summary is answered above the line from the owner's data (mockup 12c);
/// text tools come in part 3.
///
/// [shortcuts] says what each shortcut opens and [onDraft] what each draft
/// opens. `app/` passes them in, because the forms belong to other features
/// (architecture rule 3). [onPaste] does the same for "Paste a bank
/// message".
Future<void> showCaptureSheet(
  BuildContext context, {
  required VoidCallback onPaste,
  Map<CaptureShortcut, VoidCallback> shortcuts = const {},
  ValueChanged<Command>? onDraft,
}) => showLoopdSheet<void>(
  context: context,
  builder: (_) => _CaptureSheet(shortcuts: shortcuts, onPaste: onPaste, onDraft: onDraft),
);

/// The five shortcut tiles before Paste, in the mockup's order.
enum CaptureShortcut { expense, lent, trip, note, task }

class _CaptureSheet extends ConsumerStatefulWidget {
  const _CaptureSheet({required this.shortcuts, required this.onPaste, required this.onDraft});

  final Map<CaptureShortcut, VoidCallback> shortcuts;
  final VoidCallback onPaste;
  final ValueChanged<Command>? onDraft;

  @override
  ConsumerState<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends ConsumerState<_CaptureSheet> {
  final _input = TextEditingController();

  /// The last answer shown, kept while the next one is worked out, so it
  /// doesn't flash away on every key.
  CaptureAnswer? _shown;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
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
    final reading = command == null ? null : CaptureReading.of(command, words, now: now);
    if (command is Question) {
      _shown = ref.watch(captureAnswerProvider(command)).value ?? _shown;
    } else {
      _shown = null;
    }
    final accent = reading == null ? null : _toneColors(reading.tone, c).$1;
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
          const SizedBox(height: 18),
          _Understood(reading: reading, answer: _shown),
          const SizedBox(height: 18),
          _LineBar(
            controller: _input,
            accent: accent,
            reading: reading,
            onGo: draft == null || onDraft == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    onDraft(draft);
                  },
          ),
        ],
      ),
    );
  }
}

/// A tone's colour and its tint.
(Color, Color) _toneColors(CaptureTone tone, LoopdColors c) => switch (tone) {
  CaptureTone.money => (c.money, c.moneyTint),
  CaptureTone.card => (c.creditCard, c.creditCardTint),
  CaptureTone.cash => (c.cash, c.cashTint),
  CaptureTone.lending => (c.lending, c.lendingTint),
  CaptureTone.travel => (c.travel, c.travelTint),
  CaptureTone.task => (c.task, c.taskTint),
  CaptureTone.notes => (c.notes, c.notesTint),
  CaptureTone.wellbeing => (c.wellbeing, c.wellbeingTint),
};

/// What the line was read as, above it (mockups 12, 12c and 12e): its
/// chips and a line under them, a question's answer, or the hint while
/// nothing is understood.
class _Understood extends StatelessWidget {
  const _Understood({required this.reading, required this.answer});

  final CaptureReading? reading;
  final CaptureAnswer? answer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reading = this.reading;
    final answer = this.answer;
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
          Wrap(spacing: 6, runSpacing: 6, children: [for (final chip in reading.chips) _Chip(chip)]),
        if (answer != null) _Answer(answer),
        if (reading.line case final line?) ...[
          if (reading.chips.isNotEmpty || answer != null) const SizedBox(height: LoopdSpace.md),
          Text(
            line,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
  }
}

/// The one input, at the bottom of the sheet near the thumb (round 44), on
/// a raised pill whose border takes the colour of what was understood, with
/// the button inside it: "Add ₹250 →". The button is grey and does nothing
/// until there is a draft to open.
class _LineBar extends StatelessWidget {
  const _LineBar({required this.controller, required this.accent, required this.reading, required this.onGo});

  final TextEditingController controller;
  final Color? accent;
  final CaptureReading? reading;
  final VoidCallback? onGo;

  static const goKey = ValueKey('capture-go');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onGo = this.onGo;
    final short = onGo == null ? null : reading?.short;
    final fill = onGo == null ? c.line : (accent ?? c.line);
    final ink = onGo == null ? c.textMuted : c.onAccent;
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
            label: onGo == null ? 'Add' : reading?.button,
            excludeSemantics: true,
            onTap: onGo,
            child: GestureDetector(
              key: goKey,
              behavior: HitTestBehavior.opaque,
              onTap: onGo,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 44,
                constraints: const BoxConstraints(minWidth: 44),
                padding: EdgeInsets.symmetric(horizontal: short == null ? 0 : 14),
                decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (short != null) ...[
                      Text(
                        short,
                        style: LoopdType.label.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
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
                decoration: BoxDecoration(color: _toneColors(row.tone, c).$1, shape: BoxShape.circle),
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
class _Chip extends StatelessWidget {
  const _Chip(this.chip);

  final CaptureChip chip;

  @override
  Widget build(BuildContext context) {
    final (color, tint) = _toneColors(chip.tone, context.colors);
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
                color: color.withValues(alpha: 0.8),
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
    final (color, tint) = _toneColors(tone, c);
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
