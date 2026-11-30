import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components/loopd_rising_background.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/app_lock_providers.dart';

/// Loopd is locked (mockup `AppLock.dc.html`, background icons, screen 10n-b,
/// chosen by the owner on 21 Nov 2026): Loopd's own icons rise slowly over a
/// dot-grid paper background, above it the floating lock tile, the title and
/// Unlock. The phone's check opens by itself when the screen first shows.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(appLockProvider.notifier).unlock();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final failed = ref.watch(appLockProvider.select((s) => s.failed));
    final checking = ref.watch(appLockProvider.select((s) => s.checking));
    return LoopdRisingBackground(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.xxxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _FloatingTile(),
                const SizedBox(height: LoopdSpace.xl),
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    'Loopd is locked',
                    textAlign: TextAlign.center,
                    style: LoopdType.pageTitle.copyWith(color: c.textPrimary, fontSize: 28),
                  ),
                ),
                const SizedBox(height: LoopdSpace.sm),
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    failed
                        ? 'Not recognised. Try again, or use your PIN.'
                        : 'Unlock with your fingerprint, face or PIN.',
                    textAlign: TextAlign.center,
                    style: LoopdType.body.copyWith(color: c.textSecondary, fontSize: 14),
                  ),
                ),
                const SizedBox(height: LoopdSpace.xl),
                _UnlockButton(busy: checking, onTap: () => ref.read(appLockProvider.notifier).unlock()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnlockButton extends StatelessWidget {
  const _UnlockButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      button: true,
      label: 'Unlock',
      excludeSemantics: true,
      onTap: busy ? null : onTap,
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: AnimatedOpacity(
          duration: LoopdMotion.of(context).quick,
          opacity: busy ? 0.6 : 1,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(color: c.vaultSolid, borderRadius: BorderRadius.circular(26)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.fingerprint_rounded, color: Color(0xFFFFFFFF), size: 22),
                const SizedBox(width: 10),
                Text('Unlock', style: LoopdType.label.copyWith(color: const Color(0xFFFFFFFF), fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The blue lock tile, bobbing gently with a soft glow under it.
class _FloatingTile extends StatefulWidget {
  const _FloatingTile();

  @override
  State<_FloatingTile> createState() => _FloatingTileState();
}

class _FloatingTileState extends State<_FloatingTile> with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LoopdMotion.of(context).reduced) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      _bob.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tile = Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: c.vaultSolid,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: c.vaultSolid.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 12)),
        ],
      ),
      child: const Icon(Icons.lock_outline_rounded, color: Color(0xFFFFFFFF), size: 40),
    );
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, -10 * Curves.easeInOut.transform(_bob.value)), child: child),
      child: tile,
    );
  }
}
