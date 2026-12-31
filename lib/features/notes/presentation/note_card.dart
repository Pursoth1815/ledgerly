import 'package:flutter/material.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_look.dart';

/// One note in the Planner's two columns (mockup 8): its colour, title, the
/// first lines or checklist rows, and when it was last edited. Tapping it
/// presses it in with a ring in its colour and shows Pin, Share and Delete
/// below; tapping again, or outside, puts them away. A text note has Copy on
/// the card itself, a checklist only in its window (owner, 1 Jan 2027). A
/// long press opens all of it to read and edit ([onLongPress]; owner, 31 Dec
/// 2026).
class NoteCard extends StatelessWidget {
  const NoteCard({
    required this.note,
    required this.now,
    required this.selected,
    required this.onTap,
    required this.onPin,
    required this.onCopy,
    required this.onDelete,
    this.onShare,
    this.onLongPress,
    super.key,
  });

  /// How many checklist rows the card shows before "+ 2 more".
  static const rowsShown = 5;

  /// How many lines of a text note the card shows.
  static const linesShown = 6;

  final Note note;
  final DateTime now;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onPin;

  /// Copies what is in it, without the title (owner, 31 Dec 2026).
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  /// Share, beside Pin, Copy and Delete (owner, 12 Dec 2026).
  final VoidCallback? onShare;
  final VoidCallback? onLongPress;

  /// A text note with something under its title.
  bool get _canCopy => !note.isChecklist && note.body.trim().isNotEmpty;

  String get _label {
    final parts = [
      if (note.title.isNotEmpty) note.title,
      if (note.isChecklist) 'checklist, ${note.itemsLeft} of ${note.items.length} left' else 'note',
      if (note.pinned) 'pinned',
      'edited ${noteDay(note.updatedAt, now).toLowerCase()}',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    final look = noteLook(context, note.colour);
    final actionFill = c.textPrimary.withValues(alpha: 0.07);
    return AnimatedScale(
      scale: selected ? 0.96 : 1,
      duration: motion.emphasis,
      curve: LoopdMotion.spring,
      child: AnimatedContainer(
        duration: motion.standard,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Color.alphaBlend(look.tint, c.background),
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? look.accent : Colors.transparent, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Semantics(
                  container: true,
                  expanded: selected,
                  child: LoopdPressable(
                    onTap: onTap,
                    onLongPress: onLongPress,
                    label: _label,
                    pressedScale: 0.98,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (note.title.isNotEmpty || note.pinned) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    note.title,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: LoopdType.bodyStrong.copyWith(
                                      color: c.textPrimary,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (note.pinned) ...[
                                  const SizedBox(width: 6),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(Icons.push_pin_rounded, size: 15, color: look.accent),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                          ..._preview(c, look),
                          // The day it was edited, at the bottom left, clear of
                          // Copy (owner, 1 Jan 2027).
                          Padding(
                            padding: EdgeInsetsDirectional.only(end: _canCopy ? 28 : 0),
                            child: Text(
                              noteDay(note.updatedAt, now),
                              style: LoopdType.caption.copyWith(color: look.accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_canCopy)
                  PositionedDirectional(
                    end: 2,
                    bottom: 0,
                    child: Semantics(
                      container: true,
                      child: LoopdPressable(
                        onTap: onCopy,
                        label: 'Copy note',
                        pressedScale: 0.85,
                        child: SizedBox.square(
                          dimension: 44,
                          child: Icon(Icons.copy_rounded, size: 17, color: look.accent),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            ClipRect(
              child: AnimatedAlign(
                duration: motion.standard,
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                heightFactor: selected ? 1 : 0,
                child: AnimatedOpacity(
                  duration: motion.standard,
                  opacity: selected ? 1 : 0,
                  child: ExcludeSemantics(
                    excluding: !selected,
                    child: Row(
                      children: [
                        _Action(
                          icon: note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                          label: note.pinned ? 'Unpin note' : 'Pin note',
                          colour: c.textPrimary,
                          fill: actionFill,
                          onTap: onPin,
                        ),
                        if (onShare case final share?)
                          _Action(
                            icon: Icons.share_outlined,
                            label: 'Share note',
                            colour: c.textPrimary,
                            fill: actionFill,
                            onTap: share,
                          ),
                        _Action(
                          icon: Icons.delete_outline_rounded,
                          label: 'Delete note',
                          colour: c.danger,
                          fill: actionFill,
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The first rows of a checklist, or the first lines of a text note.
  List<Widget> _preview(LoopdColors c, LoopdNoteColour look) {
    final line = LoopdType.body.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45);
    if (!note.isChecklist) {
      final body = note.body.trim();
      if (body.isEmpty) return const [];
      return [
        Text(body, maxLines: linesShown, overflow: TextOverflow.ellipsis, style: line),
        const SizedBox(height: 10),
      ];
    }
    if (note.items.isEmpty) return const [];
    final more = note.items.length - rowsShown;
    return [
      // Ticked rows last, as in the note (owner, 12 Dec 2026).
      for (final item in tickedLast(note.items).take(rowsShown))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: item.done ? look.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: look.accent, width: 1.5),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  item.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: item.done
                      ? line.copyWith(
                          color: c.textMuted,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: c.textMuted,
                        )
                      : line,
                ),
              ),
            ],
          ),
        ),
      if (more > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('+ $more more', style: line.copyWith(color: c.textMuted)),
        ),
      const SizedBox(height: 3),
    ];
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.colour,
    required this.fill,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color colour;
  final Color fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: label,
        pressedScale: 0.94,
        child: Container(
          height: 46,
          color: fill,
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: colour),
        ),
      ),
    ),
  );
}
