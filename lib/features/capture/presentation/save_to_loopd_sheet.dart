import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// What Save to Loopd keeps the text as.
enum SaveAs { note, task, bank }

/// Opens Save to Loopd (mockup 8c) for text shared into Loopd or chosen with
/// "Save to Loopd" in another app's text-selection menu ([selected]). It
/// says what the text is to be: a note, a task or a bank message. Nothing is
/// saved here: `app/` opens the sheet for the answer, because those belong
/// to other features (architecture rule 3).
///
/// [found] is what a bank message in the text holds, such as "Payment found
/// · ₹175 at CHAI KINGS". With it, Bank message comes first, in green.
Future<SaveAs?> showSaveToLoopdSheet(
  BuildContext context, {
  required String text,
  bool selected = false,
  String? found,
}) => showLoopdSheet<SaveAs>(
  context: context,
  builder: (_) => SaveToLoopdSheet(text: text, selected: selected, found: found),
);

/// The first line of [text] as a task, and the rest as its details (8c).
({String title, String details}) taskFromText(String text) {
  final lines = text.trim().split('\n');
  return (title: lines.first.trim(), details: lines.skip(1).join('\n').trim());
}

class SaveToLoopdSheet extends StatelessWidget {
  const SaveToLoopdSheet({required this.text, this.selected = false, this.found, super.key});

  final String text;
  final bool selected;
  final String? found;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = taskFromText(text).title;
    final shortTitle = title.length > 40 ? '${title.substring(0, 39)}…' : title;
    final hasDetails = taskFromText(text).details.isNotEmpty;
    final note = _Choice(
      as: SaveAs.note,
      label: 'Note',
      line: 'A new note with this text',
      icon: Icons.sticky_note_2_outlined,
      color: c.notes,
      tint: c.notesTint,
    );
    final task = _Choice(
      as: SaveAs.task,
      label: 'Task',
      line: hasDetails ? '“$shortTitle” as the task, the rest as its details' : '“$shortTitle” as the task',
      icon: Icons.check_circle_outline_rounded,
      color: c.task,
      tint: c.taskTint,
    );
    final payment = found;
    final bank = _Choice(
      as: SaveAs.bank,
      label: 'Bank message',
      line: payment ?? 'Check it for a payment',
      icon: Icons.currency_rupee_rounded,
      color: c.money,
      tint: c.moneyTint,
      found: payment != null,
    );
    // It scrolls on a short screen or with large text.
    return SingleChildScrollView(
      child: Column(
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
                      child: Text('Save to Loopd', style: LoopdType.title.copyWith(color: c.textPrimary)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected ? 'Text you selected in another app' : 'Shared from another app',
                      style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Semantics(
                container: true,
                child: LoopdRoundButton(
                  icon: Icons.close_rounded,
                  iconSize: 18,
                  label: 'Close',
                  background: c.surfaceRaised,
                  foreground: c.textPrimary,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
            decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(22)),
            child: Text(
              text.trim(),
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.55),
            ),
          ),
          const SizedBox(height: LoopdSpace.lg),
          Text('SAVE IT AS', style: LoopdType.caption.copyWith(color: c.textMuted, letterSpacing: 0.4)),
          const SizedBox(height: 10),
          for (final (index, choice) in (payment != null ? [bank, note, task] : [note, task, bank]).indexed) ...[
            if (index > 0) const SizedBox(height: 10),
            _ChoiceRow(choice: choice),
          ],
          const SizedBox(height: LoopdSpace.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
            decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 18, color: c.vault),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Read on this phone only. Nothing is saved until you save it on the next screen.',
                    style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice {
  const _Choice({
    required this.as,
    required this.label,
    required this.line,
    required this.icon,
    required this.color,
    required this.tint,
    this.found = false,
  });

  final SaveAs as;
  final String label;
  final String line;
  final IconData icon;
  final Color color;
  final Color tint;

  /// A payment was found: the row is green.
  final bool found;
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.choice});

  final _Choice choice;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: () => Navigator.of(context).pop(choice.as),
        label: '${choice.label}. ${choice.line}',
        pressedScale: 0.98,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
          decoration: BoxDecoration(
            color: choice.found ? choice.tint : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: choice.found ? choice.color : c.line, width: choice.found ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: choice.tint, shape: BoxShape.circle),
                child: Icon(choice.icon, size: 22, color: choice.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(choice.label, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(
                      choice.line,
                      style: LoopdType.small.copyWith(
                        color: choice.found ? choice.color : c.textSecondary,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
