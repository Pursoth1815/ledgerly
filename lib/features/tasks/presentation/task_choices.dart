import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// A labelled row of chips with one chosen (mockups 9c and 10g).
class TaskChoices<T> extends StatelessWidget {
  const TaskChoices({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String label;
  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(label, style: LoopdType.caption.copyWith(color: c.textMuted)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Wrap(
          spacing: 6,
          // The 44 px touch height already spaces the rows.
          runSpacing: 0,
          children: [
            for (final (value, name) in choices)
              Semantics(
                container: true,
                child: LoopdPressable(
                  onTap: () => onChanged(value),
                  label: '$label: $name',
                  selected: value == selected,
                  child: SizedBox(
                    height: LoopdSize.minTouch,
                    child: Center(
                      widthFactor: 1,
                      child: AnimatedContainer(
                        duration: motion.standard,
                        curve: LoopdMotion.ease,
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: value == selected ? c.notesTint : const Color(0x00000000),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(
                            color: value == selected ? c.notes : c.line,
                            width: value == selected ? 1.5 : 1,
                          ),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            name,
                            style: LoopdType.small.copyWith(color: value == selected ? c.notes : c.textSecondary),
                          ),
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
