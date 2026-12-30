import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_spacing.dart';

/// The spot's photo, filling its space; a tap opens it large. [missing]
/// shows when it can't be opened.
class ParkedPhoto extends ConsumerStatefulWidget {
  const ParkedPhoto({
    required this.photo,
    required this.height,
    required this.radius,
    required this.missing,
    super.key,
  });

  final VaultFile photo;
  final double height;
  final double radius;
  final Widget missing;

  @override
  ConsumerState<ParkedPhoto> createState() => _ParkedPhotoState();
}

class _ParkedPhotoState extends ConsumerState<ParkedPhoto> {
  /// Sharp enough to zoom in on a pillar's number.
  static const _widthPx = 1600;

  late Future<Uint8List?> _bytes = _open();

  Future<Uint8List?> _open() async {
    try {
      return (await ref.read(vaultFilesProvider).open(widget.photo, _widthPx)).firstOrNull;
    } on FileException {
      return null;
    }
  }

  @override
  void didUpdateWidget(ParkedPhoto old) {
    super.didUpdateWidget(old);
    if (old.photo.id != widget.photo.id) _bytes = _open();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return LoopdShimmer(
          label: 'Opening the photo',
          child: LoopdSkeleton.card(height: widget.height, radius: widget.radius),
        );
      }
      final bytes = snapshot.data;
      if (bytes == null) return widget.missing;
      return LoopdPressable(
        label: 'Photo of the spot. Opens it large',
        onTap: () => unawaited(
          Navigator.of(
            context,
            rootNavigator: true,
          ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _LargePhoto(bytes))),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: Image.memory(
            bytes,
            width: double.infinity,
            height: widget.height,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => widget.missing,
          ),
        ),
      );
    },
  );
}

class _LargePhoto extends StatelessWidget {
  const _LargePhoto(this.bytes);

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF000000),
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            maxScale: 5,
            child: Semantics(
              image: true,
              label: 'Photo of the spot',
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          Positioned(
            top: LoopdSpace.md,
            right: LoopdSpace.lg,
            child: LoopdRoundButton(
              icon: Icons.close_rounded,
              label: 'Close',
              background: const Color(0x99343B4A),
              foreground: const Color(0xFFFFFFFF),
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
