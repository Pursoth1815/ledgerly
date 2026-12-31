import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/upi_ids.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_throw.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// Opens the UPI IDs of [account] over its QR (mockup `UpiQr.dc.html`, 36d).
/// Tapping one shows its QR from then on; sliding one left deletes it, with
/// Undo. True when Add UPI ID was tapped.
Future<bool> showUpiIdsSheet(BuildContext context, {required LedgerAccount account}) async =>
    await showLoopdSheet<bool>(
      context: context,
      raised: true,
      builder: (_) => UpiIdsSheet(account: account),
    ) ??
    false;

/// Only the IDs, as black cards with a gold edge: the owner knows them by
/// the ID, not by the app it came from (owner, 31 Dec 2026).
class UpiIdsSheet extends ConsumerStatefulWidget {
  const UpiIdsSheet({required this.account, super.key});

  final LedgerAccount account;

  @override
  ConsumerState<UpiIdsSheet> createState() => _UpiIdsSheetState();
}

class _UpiIdsSheetState extends ConsumerState<UpiIdsSheet> with SingleTickerProviderStateMixin {
  static const _step = 100;
  static const _rise = 550;

  /// The sheet is on its way up before its first card.
  static const _wait = 250;

  /// The cards after this one come in together.
  static const _apart = 6;

  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _wait + _apart * _step + _rise),
  );
  bool _chosen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LoopdMotion.of(context).reduced) {
      _in.value = 1;
    } else if (_in.isDismissed) {
      _in.forward();
    }
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  /// Each one rises in after the one before (owner, 31 Dec 2026).
  Widget _rising(int index, Widget child) {
    final total = _in.duration!.inMilliseconds;
    final start = _wait + math.min(index, _apart) * _step;
    final motion = CurvedAnimation(
      parent: _in,
      curve: Interval(start / total, (start + _rise) / total, curve: const Cubic(0.2, 1.1, 0.3, 1)),
    );
    return AnimatedBuilder(
      animation: motion,
      builder: (context, child) => Opacity(
        opacity: motion.value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 34 * (1 - motion.value)),
          child: Transform.scale(scale: 0.96 + 0.04 * motion.value, child: child),
        ),
      ),
      child: child,
    );
  }

  Future<void> _choose(String id, {required bool shown}) async {
    if (_chosen) return;
    _chosen = true;
    final motion = LoopdMotion.of(context);
    if (!shown) {
      await ref.read(upiIdBookProvider).show(id);
      // Long enough to see the gold move to it.
      await Future<void>.delayed(motion.standard * 1.6);
    }
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<bool> _delete(String id, {required bool last}) async {
    final book = ref.read(upiIdBookProvider);
    final row = await book.remove(id);
    if (row == null || !mounted) return row != null;
    showLoopdToast(
      context,
      'Deleted $id',
      kind: LoopdToastKind.deleted,
      action: 'Undo',
      onAction: () => unawaited(book.restore(row)),
    );
    if (last) Navigator.of(context).pop(false);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ids = ref.watch(ownUpiIdsProvider).value?[widget.account.id];
    final all = ids?.all ?? const <String>[];
    return SingleChildScrollView(
      // Room for the light around the cards.
      clipBehavior: Clip.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Your UPI IDs', style: LoopdType.title.copyWith(color: c.textPrimary)),
          const SizedBox(height: 2),
          Text(
            [?widget.account.bankName, widget.account.nickname].join(' · '),
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: LoopdSpace.lg),
          for (final (i, id) in all.indexed)
            LoopdThrow.row(
              key: ValueKey(id),
              onLeft: () => _delete(id, last: all.length == 1),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _rising(
                  i,
                  _IdCard(
                    id: id,
                    shown: id == ids!.shown,
                    onTap: () => _choose(id, shown: id == ids.shown),
                  ),
                ),
              ),
            ),
          _rising(
            all.length,
            LoopdDashedButton(
              label: 'Add UPI ID',
              color: c.textPrimary,
              height: 54,
              radius: 20,
              onTap: () => Navigator.of(context).pop(true),
            ),
          ),
          const SizedBox(height: LoopdSpace.md),
          Text(
            'Slide one left to delete it',
            textAlign: TextAlign.center,
            style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

const _gold = [Color(0xFFFFE9A8), Color(0xFFD99A1C), Color(0xFF8A5A0A), Color(0xFFFFDF8A)];

class _IdCard extends StatelessWidget {
  const _IdCard({required this.id, required this.shown, required this.onTap});

  final String id;
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFFFFFFF);
    final [name, handle] = id.split('@');
    return Semantics(
      container: true,
      child: LoopdPressable(
        onTap: onTap,
        label: id,
        selected: shown,
        child: TweenAnimationBuilder(
          tween: Tween<double>(end: shown ? 1 : 0),
          duration: LoopdMotion.of(context).standard,
          builder: (context, gold, child) => CustomPaint(
            painter: _MetalPainter(gold),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 9, 16, 9),
                child: Row(
                  children: [
                    Expanded(child: child!),
                    const SizedBox(width: 14),
                    Opacity(
                      opacity: gold,
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * gold,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFFFE9A8), Color(0xFFD99A1C)],
                            ),
                          ),
                          child: const Icon(Icons.check_rounded, size: 17, color: Color(0xFF1A1206)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.small.copyWith(color: white.withValues(alpha: 0.78)),
              ),
              // What tells two IDs apart, so it is never cut.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '@$handle',
                  style: LoopdType.title.copyWith(color: white, fontSize: 19, letterSpacing: -0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Black metal with a thin edge: faint gold, and bright with a soft light
/// around it when [gold] is 1.
class _MetalPainter extends CustomPainter {
  const _MetalPainter(this.gold);

  final double gold;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(all, const Radius.circular(20));
    canvas
      ..drawRRect(
        shape.shift(Offset(0, 8 + 6 * gold)),
        Paint()
          ..color = Color.lerp(const Color(0x40000000), const Color(0x59D99A1C), gold)!
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 + 7 * gold),
      )
      ..drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-0.8, -1),
            end: Alignment(0.8, 1),
            colors: [Color(0xFF1B1C22), Color(0xFF08090C), Color(0xFF000000)],
            stops: [0, 0.55, 1],
          ).createShader(all),
      );
    // The light in its top right corner.
    final light = Color.lerp(const Color(0xFF2A2C34), const Color(0xFF6B4A12), gold)!;
    final corner = Rect.fromCenter(center: all.topRight, width: size.width * 1.24, height: size.height * 2.1);
    canvas
      ..save()
      ..clipRRect(shape)
      ..translate(corner.center.dx, corner.center.dy)
      ..scale(1, corner.height / corner.width)
      ..drawCircle(
        Offset.zero,
        corner.width / 2,
        Paint()
          ..shader = RadialGradient(colors: [light, light.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: corner.width / 2)),
      )
      ..restore();
    final stroke = 1.5 + 0.5 * gold;
    const faint = [0.62, 0.40, 0.24, 0.42];
    canvas.drawRRect(
      shape.deflate(stroke / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [for (final (i, colour) in _gold.indexed) colour.withValues(alpha: faint[i] + (1 - faint[i]) * gold)],
          stops: const [0, 0.35, 0.62, 1],
        ).createShader(all),
    );
  }

  @override
  bool shouldRepaint(_MetalPainter oldDelegate) => oldDelegate.gold != gold;
}
