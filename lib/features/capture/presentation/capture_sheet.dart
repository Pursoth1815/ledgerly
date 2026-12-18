import 'package:command_parser/command_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../domain/capture_answer.dart';
import '../domain/capture_reading.dart';
import 'providers/capture_providers.dart';

/// Opens the capture sheet, reachable from every tab (mockups 12 and 12e).
///
/// The line is read on every keystroke by the offline assistant's rules
/// (`packages/command_parser`, never called AI), which show what they
/// understood as chips. The button closes the sheet and hands the draft to
/// [onDraft], which opens its form filled in: nothing is saved from the line
/// itself. A question or a summary is answered inside the input card from
/// the owner's data (part 2, mockup 12c); text tools come in part 3.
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

/// The five "Or start from" shortcuts, in the mockup's order.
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
          _CommandBox(controller: _input, accent: accent, reading: reading, answer: _shown),
          if (reading?.button case final label?) ...[
            const SizedBox(height: LoopdSpace.md),
            LoopdButton(
              label: label,
              accent: accent,
              onTap: draft == null || onDraft == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onDraft(draft);
                    },
            ),
          ],
          const SizedBox(height: 18),
          Text('Or start from', style: LoopdType.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (shortcut, label, color, icon, phase) in [
                (CaptureShortcut.expense, 'Expense', c.money, Icons.currency_rupee_rounded, 2),
                (CaptureShortcut.lent, 'Lent', c.lending, Icons.handshake_outlined, 4),
                (CaptureShortcut.trip, 'Trip', c.travel, Icons.confirmation_number_outlined, 5),
                (CaptureShortcut.note, 'Note', c.notes, Icons.sticky_note_2_outlined, 7),
                (CaptureShortcut.task, 'Task', c.task, Icons.check_circle_outline_rounded, 7),
              ])
                Expanded(
                  child: _Shortcut(
                    label: label,
                    color: color,
                    icon: icon,
                    onTap: () {
                      final open = widget.shortcuts[shortcut];
                      if (open == null) return soon(label, phase);
                      Navigator.of(context).pop();
                      open();
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LoopdRadius.card),
              border: Border.all(color: c.line),
            ),
            child: _SheetRow(
              label: 'Paste a bank message',
              leading: Icon(Icons.content_paste_rounded, size: 20, color: c.money),
              onTap: () {
                Navigator.of(context).pop();
                widget.onPaste();
              },
            ),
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

/// The one input, on a raised surface whose border and pen take the colour
/// of what was understood, with its chips and line underneath (mockup 12),
/// or a question's answer (mockup 12c).
class _CommandBox extends StatelessWidget {
  const _CommandBox({required this.controller, required this.accent, required this.reading, required this.answer});

  final TextEditingController controller;
  final Color? accent;
  final CaptureReading? reading;
  final CaptureAnswer? answer;

  static const clearKey = ValueKey('capture-clear');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reading = this.reading;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(LoopdRadius.section),
        border: Border.all(color: accent ?? c.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_outlined, size: 20, color: accent ?? c.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  style: LoopdType.heading.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
                  cursorColor: c.textPrimary,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration.collapsed(
                    hintText: 'spent 250 on lunch hdfc upi',
                    hintStyle: LoopdType.heading.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (controller.text.isNotEmpty) ...[
                const SizedBox(width: LoopdSpace.sm),
                LoopdRoundButton(
                  key: clearKey,
                  icon: Icons.close_rounded,
                  label: 'Clear',
                  size: 32,
                  background: c.line,
                  foreground: c.textSecondary,
                  onTap: controller.clear,
                ),
              ],
            ],
          ),
          if (reading != null && reading.chips.isNotEmpty) ...[
            const SizedBox(height: LoopdSpace.md),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final chip in reading.chips) _Chip(chip)]),
          ],
          if (answer case final answer?) ...[const SizedBox(height: LoopdSpace.md), _Answer(answer)],
          if (reading?.line case final line?) ...[
            const SizedBox(height: LoopdSpace.md),
            Text(
              line,
              style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
          ],
          if (reading == null) ...[
            const SizedBox(height: LoopdSpace.md),
            Text(
              'Type a payment, a loan, a task or a question.',
              style: LoopdType.small.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
            ),
          ],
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
              color: c.surface,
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

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.label, required this.color, required this.icon, required this.onTap});

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'New $label',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, size: 22, color: c.onAccent),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row that opens something: the paste sheet.
class _SheetRow extends StatelessWidget {
  const _SheetRow({required this.label, required this.leading, required this.onTap});

  final String label;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                leading,
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Text(label, style: LoopdType.body.copyWith(color: c.textPrimary)),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
