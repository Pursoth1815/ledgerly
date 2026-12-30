import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/place_finder.dart';
import '../../../core/settings/parking_setting.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'found_slider.dart';
import 'parked_car.dart';
import 'parked_photo.dart';
import 'parking_text.dart';

/// Today's parked card (33d): the photo, or the car, in a painted bay; how
/// long ago; Open in Maps; and the car to slide once it is found. Dark like a
/// road in both themes. Nothing when nothing is parked.
class ParkedCard extends ConsumerStatefulWidget {
  const ParkedCard({this.clock = DateTime.now, super.key});

  /// The current time; replaced in tests.
  final DateTime Function() clock;

  @override
  ConsumerState<ParkedCard> createState() => _ParkedCardState();
}

class _ParkedCardState extends ConsumerState<ParkedCard> {
  static const _white = Color(0xFFFFFFFF);

  /// Keeps "1 h 50 min" right while Today is open.
  late final Timer _minute;

  @override
  void initState() {
    super.initState();
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _minute.cancel();
    super.dispose();
  }

  Future<void> _found(ParkedSpot spot) async {
    final parking = ref.read(parkingProvider.notifier);
    await parking.save(null);
    // Still here: the card goes with the next frame.
    if (!mounted) return;
    final gone = switch ((spot.place, spot.photo)) {
      (_?, _?) => 'Place and photo deleted',
      (_, _?) => 'Photo deleted',
      _ => 'Place deleted',
    };
    showLoopdToast(context, 'Found it · $gone', action: 'Undo', onAction: () => unawaited(parking.save(spot)));
  }

  Future<void> _openMaps(ParkedSpot spot) async {
    final place = spot.place!;
    final opened = await ref.read(placeFinderProvider).openInMaps(place.latitude, place.longitude);
    if (!opened && mounted) {
      showLoopdToast(context, 'There is no maps app on this phone', kind: LoopdToastKind.problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spot = ref.watch(parkingProvider).value;
    if (spot == null) return const SizedBox.shrink();
    final now = widget.clock();
    const car = SizedBox(
      height: 164,
      child: Center(child: RotatedBox(quarterTurns: 3, child: ParkedCar(width: 158))),
    );
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF343B4A), Color(0xFF272D3A)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: const _BayPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
              child: switch (spot.photo) {
                final photo? => ParkedPhoto(photo: photo, height: 164, radius: 10, missing: car),
                null => car,
              },
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: LoopdSpace.sm,
            runSpacing: 10,
            children: [
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(parkedForText(spot.at, now), style: LoopdType.title.copyWith(fontSize: 20, color: _white)),
                    Text(
                      parkedAtText(spot.at, now),
                      style: LoopdType.small.copyWith(fontWeight: FontWeight.w500, color: const Color(0xFFD5DAE5)),
                    ),
                  ],
                ),
              ),
              if (spot.place != null)
                LoopdPressable(
                  onTap: () => _openMaps(spot),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF454B5A),
                      borderRadius: BorderRadius.circular(LoopdRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.open_in_new_rounded, size: 17, color: _white),
                        const SizedBox(width: 7),
                        Text(
                          'Open in Maps',
                          style: LoopdType.label.copyWith(fontWeight: FontWeight.w800, color: _white),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          FoundSlider(onFound: () => unawaited(_found(spot))),
        ],
      ),
    );
  }
}

/// The bay's painted lines: left, top and right.
class _BayPainter extends CustomPainter {
  const _BayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // One path, so the corners are not painted twice.
    canvas.drawPath(
      Path()
        ..moveTo(2.5, size.height - 2.5)
        ..lineTo(2.5, 2.5)
        ..lineTo(size.width - 2.5, 2.5)
        ..lineTo(size.width - 2.5, size.height - 2.5),
      Paint()
        ..color = const Color(0xD9F3F5F9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BayPainter old) => false;
}
