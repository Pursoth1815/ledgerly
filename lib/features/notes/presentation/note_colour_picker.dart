import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/planner/planner_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'note_look.dart';

/// Every hue once round, as the wheel and its small dot show them.
const noteRainbow = SweepGradient(
  colors: [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ],
);

/// Any colour for a note, from a round wheel (owner, 1 Jan 2027). Gives back
/// the one picked, or null when the sheet is closed.
Future<NoteColour?> showNoteColourPicker(BuildContext context, NoteColour current) => showLoopdSheet<NoteColour>(
  context: context,
  title: 'Pick a colour',
  builder: (_) => NoteColourPicker(current: current),
);

class NoteColourPicker extends StatefulWidget {
  const NoteColourPicker({required this.current, super.key});

  final NoteColour current;

  static const wheelKey = ValueKey('note-colour-wheel');

  @override
  State<NoteColourPicker> createState() => _NoteColourPickerState();
}

class _NoteColourPickerState extends State<NoteColourPicker> {
  /// Null until the first build, which knows the theme.
  HSVColor? _picked;

  static const _size = 248.0;

  /// The hue is the way round, and how strong it is the way out.
  void _pickAt(Offset at) {
    final from = at - const Offset(_size / 2, _size / 2);
    final hue = (math.atan2(from.dy, from.dx) * 180 / math.pi) % 360;
    setState(() => _picked = HSVColor.fromAHSV(1, hue, math.min(1, from.distance / (_size / 2)), 1));
  }

  void _turn(double by) => setState(() => _picked = _picked!.withHue((_picked!.hue + by) % 360));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final picked = _picked ??= HSVColor.fromColor(noteDot(context, widget.current)).withValue(1);
    final colour = NoteColour.custom(picked.toColor().toARGB32());
    final look = noteLook(context, colour);
    final angle = picked.hue * math.pi / 180;
    final thumb =
        const Offset(_size / 2, _size / 2) + Offset(math.cos(angle), math.sin(angle)) * (picked.saturation * _size / 2);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Semantics(
              container: true,
              slider: true,
              label: 'Colour',
              value: hueName(picked.hue),
              increasedValue: hueName((picked.hue + 30) % 360),
              decreasedValue: hueName((picked.hue - 30) % 360),
              onIncrease: () => _turn(30),
              onDecrease: () => _turn(-30),
              // The wheel takes its touches at once, so dragging down on it
              // never pulls the sheet down.
              child: RawGestureDetector(
                gestures: {
                  EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
                },
                child: Listener(
                  key: NoteColourPicker.wheelKey,
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) => _pickAt(event.localPosition),
                  onPointerMove: (event) => _pickAt(event.localPosition),
                  child: SizedBox.square(
                    dimension: _size,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: noteRainbow),
                          child: SizedBox.square(dimension: _size),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)]),
                          ),
                          child: SizedBox.square(dimension: _size),
                        ),
                        Positioned(
                          left: thumb.dx - 17,
                          top: thumb.dy - 17,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: picked.toColor(),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFFFFFFF), width: 4),
                              boxShadow: const [
                                BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 2)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: LoopdSpace.xl),
          // How the note will look: its card and its edge.
          ExcludeSemantics(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: look.tint, borderRadius: BorderRadius.circular(LoopdRadius.card)),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: look.accent, width: 5)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(LoopdSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your note', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                      const SizedBox(height: 2),
                      Text('Today', style: LoopdType.caption.copyWith(color: look.accent)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: LoopdSpace.lg),
          LoopdButton(label: 'Use this colour', accent: look.accent, onTap: () => Navigator.of(context).pop(colour)),
        ],
      ),
    );
  }
}

/// What a screen reader calls a hue.
@visibleForTesting
String hueName(double hue) => const [
  'Red',
  'Orange',
  'Yellow',
  'Lime',
  'Green',
  'Mint',
  'Cyan',
  'Sky',
  'Blue',
  'Purple',
  'Pink',
  'Rose',
][(hue / 30).round() % 12];
