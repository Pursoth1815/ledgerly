import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/platform/vault_files.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';

final _log = Logger('features.profile');

/// The profile picture in a circle, or a person on the Vault's tint when
/// there is none (owner, 12 Dec 2026). [photo] is the file to show; the
/// picture is opened from the encrypted file store once and kept.
class ProfileAvatar extends ConsumerStatefulWidget {
  const ProfileAvatar({required this.photo, this.size = 104, super.key});

  final VaultFile? photo;
  final double size;

  @override
  ConsumerState<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends ConsumerState<ProfileAvatar> {
  static final _opened = <String, Future<Uint8List?>>{};

  /// Opened once and kept. A failure is tried again once, after a moment,
  /// and is not kept, so the next build tries again (owner, 13 Dec 2026: on
  /// Today the picture stayed the empty person after one failed start).
  Future<Uint8List?> _open(VaultFile file, int px) {
    final key = '${file.id}@$px';
    return _opened.putIfAbsent(key, () async {
      final files = ref.read(vaultFilesProvider);
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          return (await files.open(file, px)).firstOrNull;
        } on Object catch (error, stack) {
          _log.warning('picture_failed', error, stack);
          if (attempt == 0) await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      }
      // Not kept: the next build opens it again.
      _opened.remove(key)?.ignore();
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = widget.size;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.vaultTint, shape: BoxShape.circle),
      child: Icon(Icons.person_rounded, size: size * 0.5, color: c.vault),
    );
    final photo = widget.photo;
    if (photo == null) return placeholder;
    final px = (size * MediaQuery.devicePixelRatioOf(context) * 2).round().clamp(320, 1200);
    return FutureBuilder<Uint8List?>(
      future: _open(photo, px),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return LoopdShimmer(
            label: 'Loading your picture',
            child: LoopdSkeleton.circle(size: size),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) return placeholder;
        return ClipOval(
          child: Image.memory(bytes, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
        );
      },
    );
  }
}
