import 'package:flutter/material.dart';

import '../../../core/platform/ticket_files.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// What Save to Loopd keeps the text, or the file, as.
enum SaveAs { note, task, bank, ticket, document }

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

/// Save to Loopd for a PDF or photo shared into Loopd (mockup V9,
/// `ShareFile.dc.html`): a ticket or a document. The file is already
/// encrypted; nothing is saved here. `app/` opens Add trip or the Vault's
/// Add a document for the answer.
Future<SaveAs?> showSaveFileToLoopdSheet(BuildContext context, {required SharedStoredFile file}) =>
    showLoopdSheet<SaveAs>(
      context: context,
      builder: (_) => SaveToLoopdSheet.file(file: file),
    );

/// The first line of [text] as a task, and the rest as its details (8c).
({String title, String details}) taskFromText(String text) {
  final lines = text.trim().split('\n');
  return (title: lines.first.trim(), details: lines.skip(1).join('\n').trim());
}

/// One sheet for text (8c) and for a file (V9), as the mockups draw them.
class SaveToLoopdSheet extends StatelessWidget {
  const SaveToLoopdSheet({required this.text, this.selected = false, this.found, super.key}) : file = null;

  const SaveToLoopdSheet.file({required SharedStoredFile this.file, super.key})
    : text = '',
      selected = false,
      found = null;

  final String text;
  final bool selected;
  final String? found;

  /// The shared file, in V9's mode.
  final SharedStoredFile? file;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shared = file;
    if (shared != null) {
      return _layout(
        context,
        subtitle: 'Shared from another app',
        preview: _FileCard(file: shared),
        choices: [
          _Choice(
            as: SaveAs.ticket,
            label: 'Ticket',
            line: 'Opens Add trip with this file attached; you fill in the journey',
            icon: Icons.confirmation_number_outlined,
            color: c.travel,
            tint: c.travelTint,
          ),
          _Choice(
            as: SaveAs.document,
            label: 'Document',
            line: 'Keep it in the Vault; you pick its name and category',
            icon: Icons.folder_special_outlined,
            color: c.vault,
            tint: c.vaultTint,
          ),
        ],
        note: 'Already encrypted on this phone. Nothing is saved until you save it on the next screen.',
      );
    }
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
    return _layout(
      context,
      subtitle: selected ? 'Text you selected in another app' : 'Shared from another app',
      preview: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(22)),
        child: Text(
          text.trim(),
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.55),
        ),
      ),
      choices: payment != null ? [bank, note, task] : [note, task, bank],
      note: 'Read on this phone only. Nothing is saved until you save it on the next screen.',
    );
  }

  Widget _layout(
    BuildContext context, {
    required String subtitle,
    required Widget preview,
    required List<_Choice> choices,
    required String note,
  }) {
    final c = context.colors;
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
                      subtitle,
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
          preview,
          const SizedBox(height: LoopdSpace.lg),
          Text('SAVE IT AS', style: LoopdType.caption.copyWith(color: c.textMuted, letterSpacing: 0.4)),
          const SizedBox(height: 10),
          for (final (index, choice) in choices.indexed) ...[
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
                    note,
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

/// The shared file (V9): its kind, its own name, and its pages and size.
class _FileCard extends StatelessWidget {
  const _FileCard({required this.file});

  final SharedStoredFile file;

  /// "210 KB" or "2.3 MB", as the Vault shows a file's size.
  static String _size(int bytes) {
    if (bytes >= 1e6) return '${(bytes / 1e6).toStringAsFixed(1)} MB';
    return '${(bytes / 1e3).ceil()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final meta = file.isPdf
        ? 'PDF · ${file.pages == 1 ? '1 page' : '${file.pages} pages'} · ${_size(file.bytes)}'
        : 'Photo · ${_size(file.bytes)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(8)),
            child: Text(
              file.isPdf ? 'PDF' : 'JPG',
              style: LoopdType.micro.copyWith(fontSize: 10, fontWeight: FontWeight.w800, color: c.textPrimary),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name ?? (file.isPdf ? 'Shared PDF' : 'Shared photo'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.label.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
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
