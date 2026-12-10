import 'package:flutter/material.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_look.dart';

/// One note in the Planner's two columns (mockup 8): its colour, title, the
/// first lines or checklist rows, and when it was last edited. Tapping it
/// presses it in with a ring in its colour and shows Pin, Edit and Delete
/// below; tapping again puts them away.
class NoteCard extends StatelessWidget {
  const NoteCard({
    required this.note,
    required this.now,
    required this.selected,
    required this.onTap,
    required this.onPin,
    required this.onEdit,
    required this.onDelete,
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
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
            Semantics(
              container: true,
              expanded: selected,
              child: LoopdPressable(
                onTap: onTap,
                label: _label,
                pressedScale: 0.98,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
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
                        const SizedBox(height: LoopdSpace.sm),
                      ],
                      ..._preview(c, look),
                      Text(
                        noteDay(note.updatedAt, now),
                        style: LoopdType.micro.copyWith(color: look.accent, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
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
                        _Action(
                          icon: Icons.edit_outlined,
                          label: 'Edit note',
                          colour: c.textPrimary,
                          fill: actionFill,
                          onTap: onEdit,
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
    final line = LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.4);
    if (!note.isChecklist) {
      final body = note.body.trim();
      if (body.isEmpty) return const [];
      return [
        Text(body, maxLines: linesShown, overflow: TextOverflow.ellipsis, style: line),
        const SizedBox(height: LoopdSpace.sm),
      ];
    }
    if (note.items.isEmpty) return const [];
    final more = note.items.length - rowsShown;
    return [
      for (final item in note.items.take(rowsShown))
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: item.done ? look.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: look.accent, width: 1.5),
                ),
              ),
              const SizedBox(width: 7),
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
          padding: const EdgeInsets.only(bottom: 5),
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
