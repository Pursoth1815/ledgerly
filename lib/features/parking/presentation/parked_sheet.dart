import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/place_finder.dart';
import '../../../core/platform/platform_api.g.dart' show PlaceStatus;
import '../../../core/platform/usage_platform.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/settings/parking_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'parked_photo.dart';
import 'parking_text.dart';

/// Parked here (33b and 33c). With nothing parked it finds this place and
/// saves it at once, even if the sheet is closed meanwhile. With something
/// parked it shows that spot, so it is never replaced by mistake.
Future<void> showParkedSheet(BuildContext context) => showLoopdSheet<void>(
  context: context,
  builder: (_) => _ParkedSheet(opener: context),
);

class _ParkedSheet extends ConsumerStatefulWidget {
  const _ParkedSheet({required this.opener});

  /// The page under the sheet, for a toast once the sheet is closed.
  final BuildContext opener;

  @override
  ConsumerState<_ParkedSheet> createState() => _ParkedSheetState();
}

class _ParkedSheetState extends ConsumerState<_ParkedSheet> {
  /// Why there is no place; null while it is being found.
  PlaceStatus? _problem;

  /// In Loopd's settings page to allow the location.
  bool _allowing = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from turning it on, in the settings or the quick settings: it
    // looks again by itself (owner, 30 Dec 2026).
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_problem != PlaceStatus.off && !_allowing) return;
        _allowing = false;
        unawaited(_find());
      },
    );
    unawaited(_start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (await ref.read(parkingProvider.future) == null && mounted) await _find();
  }

  Future<void> _find() async {
    final parking = ref.read(parkingProvider.notifier);
    final finder = ref.read(placeFinderProvider);
    final opener = widget.opener;
    setState(() => _problem = null);
    final found = await finder.find();
    if (found.status == PlaceStatus.found) {
      await parking.add(place: (latitude: found.latitude, longitude: found.longitude, metres: found.metres));
    } else if (mounted) {
      setState(() => _problem = found.status);
    } else if (opener.mounted) {
      showLoopdToast(opener, 'Place not saved · ${_problemText(found.status).$1}', kind: LoopdToastKind.problem);
    }
  }

  /// Android asks again, or, once it no longer does, Loopd's own settings
  /// page opens.
  Future<void> _allow() async {
    await _find();
    if (!mounted || _problem != PlaceStatus.denied) return;
    _allowing = true;
    await ref.read(usagePlatformProvider).openAppInfo();
  }

  Future<void> _takePhoto() async {
    final parking = ref.read(parkingProvider.notifier);
    try {
      final photo = await ref.read(vaultFilesProvider).takePhoto();
      if (photo != null) await parking.add(photo: photo);
    } on FileException {
      if (mounted) {
        showLoopdToast(context, 'That photo could not be added. Try another one.', kind: LoopdToastKind.problem);
      }
    }
  }

  static (String, String) _problemText(PlaceStatus status) => switch (status) {
    PlaceStatus.denied => (
      "Loopd can't see your place",
      'It needs your precise location, only while you use Loopd. Or take a photo of the level or a pillar number.',
    ),
    PlaceStatus.off => (
      'Location is off on this phone',
      'Turn it on and come back: your place is then found by itself. Or take a photo of the level or a pillar number.',
    ),
    PlaceStatus.found || PlaceStatus.notFound => (
      "Your place can't be found here",
      'This is usual in a basement. A photo of the level or a pillar number will do.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spot = ref.watch(parkingProvider).value;
    final problem = _problem;
    const gap = SizedBox(height: 18);
    final List<Widget> content;
    if (spot != null) {
      final place = spot.place;
      final when = savedAtText(spot.at, DateTime.now());
      content = [
        switch (spot.photo) {
          final photo? => ParkedPhoto(photo: photo, height: 176, radius: LoopdRadius.section, missing: const _Pin()),
          null => const _Pin(),
        },
        gap,
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.moneyTint, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: 22, color: c.money),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: _Lines(
                  place == null ? 'Photo saved' : 'Place saved',
                  place == null ? when : '$when · within ${place.metres.ceil()} m',
                ),
              ),
            ],
          ),
        ),
        gap,
        _PhotoRow(added: spot.photo != null, onTap: _takePhoto),
        gap,
        LoopdButton(label: 'Done', onTap: () => Navigator.of(context).pop()),
      ];
    } else if (problem == null) {
      content = [
        const _Pin(),
        gap,
        Semantics(
          liveRegion: true,
          child: const _Lines('Finding your place…', 'It is saved by itself, even if you close this.'),
        ),
      ];
    } else {
      final (title, detail) = _problemText(problem);
      const photo = 'Take a photo';
      // What can be put right comes first; in a basement, the photo does.
      final (first, onFirst, second, onSecond) = switch (problem) {
        PlaceStatus.off => ('Turn on location', ref.read(placeFinderProvider).openLocationSettings, photo, _takePhoto),
        PlaceStatus.denied => ('Allow location', _allow, photo, _takePhoto),
        _ => (photo, _takePhoto, 'Try again', _find),
      };
      content = [
        Container(
          height: 176,
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.section)),
          child: Icon(Icons.location_off_outlined, size: 72, color: c.textMuted),
        ),
        gap,
        Semantics(liveRegion: true, child: _Lines(title, detail)),
        gap,
        LoopdButton(
          label: first,
          icon: first == photo ? Icons.photo_camera_outlined : Icons.location_on_outlined,
          onTap: onFirst,
        ),
        const SizedBox(height: 10),
        LoopdPressable(
          onTap: onSecond,
          child: Container(
            constraints: const BoxConstraints(minHeight: LoopdSize.minTouch),
            alignment: Alignment.center,
            child: Text(second, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
          ),
        ),
      ];
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Parked here', style: LoopdType.title.copyWith(color: c.textPrimary)),
                ),
              ),
              LoopdRoundButton(
                icon: Icons.close_rounded,
                label: 'Close',
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          gap,
          ...content,
        ],
      ),
    );
  }
}

/// A heading with a line under it.
class _Lines extends StatelessWidget {
  const _Lines(this.title, this.detail);

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: LoopdType.heading.copyWith(color: c.textPrimary)),
        const SizedBox(height: 2),
        Text(
          detail,
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 19 / 13),
        ),
      ],
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.added, required this.onTap});

  final bool added;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: c.line, width: 1.5),
          borderRadius: BorderRadius.circular(LoopdRadius.card),
        ),
        child: Row(
          children: [
            Icon(Icons.photo_camera_outlined, size: 24, color: c.parking),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    added ? 'Take another photo' : 'Add a photo',
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    added ? 'It takes the place of this one' : 'The level or a pillar number helps',
                    style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The pin on its rings (33b).
class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        height: 176,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.parkingTint, borderRadius: BorderRadius.circular(LoopdRadius.section)),
        child: CustomPaint(
          painter: _RingsPainter(c.parking),
          child: Align(
            alignment: const Alignment(0, -0.35),
            child: Stack(
              alignment: const Alignment(0, -0.28),
              children: [
                Icon(Icons.location_on, size: 96, color: c.parking),
                // Covers the icon's own hole.
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.parking, shape: BoxShape.circle),
                  child: Text(
                    'P',
                    textScaler: TextScaler.noScaling,
                    style: LoopdType.title.copyWith(fontSize: 32, height: 1, color: c.onAccent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (radius, opacity) in [(34.0, 0.55), (68.0, 0.32), (106.0, 0.2), (150.0, 0.12)]) {
      canvas.drawCircle(
        Offset(size.width / 2, 112),
        radius,
        Paint()
          ..color = color.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.color != color;
}
