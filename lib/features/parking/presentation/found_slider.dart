import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'parked_car.dart';

/// Found it (33d): the car slides to the right end with a trail of light
/// behind it. Let go early, it goes back. A screen reader finds a plain
/// button.
class FoundSlider extends StatefulWidget {
  const FoundSlider({required this.onFound, super.key});

  static const carKey = ValueKey('parked-car');

  final VoidCallback onFound;

  @override
  State<FoundSlider> createState() => _FoundSliderState();
}

class _FoundSliderState extends State<FoundSlider> with SingleTickerProviderStateMixin {
  static const _height = 71.0;
  static const _carWidth = 80.0;
  static const _gap = 12.0;
  static const _light = Color(0xFFF0ABFC);

  /// Let go this far along, it counts as the end.
  static const _nearEnd = 0.85;

  /// 0 with the car at the left, 1 at the right end.
  late final _way = AnimationController(vsync: this);
  bool _found = false;

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  void _finish() {
    if (_found) return;
    _found = true;
    _way.value = 1;
    HapticFeedback.lightImpact().ignore();
    widget.onFound();
  }

  void _letGo() {
    if (_found) return;
    if (_way.value >= _nearEnd) return _finish();
    unawaited(_way.animateTo(0, duration: LoopdMotion.of(context).standard, curve: Curves.easeOut));
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Found it',
    hint: 'Deletes this place',
    excludeSemantics: true,
    onTap: _finish,
    child: LayoutBuilder(
      builder: (context, box) {
        final travel = box.maxWidth - _carWidth - _gap * 2;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (drag) {
            if (_found) return;
            _way.value += drag.delta.dx / travel;
            if (_way.value == 1) _finish();
          },
          onHorizontalDragEnd: (_) => _letGo(),
          onHorizontalDragCancel: _letGo,
          child: Container(
            height: _height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF434B5E),
              borderRadius: BorderRadius.circular(LoopdRadius.section),
            ),
            child: AnimatedBuilder(
              animation: _way,
              builder: (context, _) {
                final left = _gap + travel * _way.value;
                return Stack(
                  children: [
                    Positioned(
                      left: _gap + _carWidth,
                      right: 18,
                      top: 0,
                      bottom: 0,
                      child: Opacity(
                        opacity: (1 - _way.value * 2.5).clamp(0, 1),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Row(
                            children: [
                              Text(
                                'Found it',
                                style: LoopdType.heading.copyWith(fontSize: 16, color: const Color(0xFFFFFFFF)),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.chevron_right_rounded, size: 22, color: _light),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (left > 28)
                      Positioned(
                        left: 18,
                        width: left - 28,
                        top: (_height - 3) / 2,
                        height: 3,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(2)),
                            gradient: LinearGradient(colors: [Color(0x00F0ABFC), Color(0xBFF0ABFC)]),
                          ),
                        ),
                      ),
                    Positioned(
                      key: FoundSlider.carKey,
                      left: left,
                      top: 0,
                      bottom: 0,
                      child: const Center(child: ParkedCar(width: _carWidth)),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    ),
  );
}
