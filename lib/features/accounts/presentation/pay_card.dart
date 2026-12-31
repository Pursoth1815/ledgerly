import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/upi_ids.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_typography.dart';
import 'account_look.dart';
import 'wallet_card.dart';

const _white = Color(0xFFFFFFFF);

/// A bank account's card turned over, tall, with its QR to be paid with
/// (mockup `UpiQr.dc.html`, 36b and 36c): the bank's own colour, the same
/// engraved rosette as its front, and [foot] under the white plate.
class PayCard extends StatelessWidget {
  const PayCard({required this.account, required this.foot, this.plate, this.square = false, super.key});

  static const width = 310.0;
  static const height = 470.0;
  static const _plateTop = 84.0;
  static const _plate = 262.0;

  final LedgerAccount account;
  final Widget foot;

  /// The QR; without one, where it will be.
  final Widget? plate;

  /// Without round corners, for the picture that is shared: chat apps round
  /// it themselves, and would show black behind ours.
  final bool square;

  /// The dark the QR is drawn in: the bank's colour, dark enough to scan.
  static Color ink(LedgerAccount account, LoopdColors colors) =>
      Color.lerp(bankColour(account.bankName, colors), const Color(0xFF000000), 0.64)!;

  @override
  Widget build(BuildContext context) {
    final base = bankColour(account.bankName, context.colors);
    final named = (account.bankName ?? '').isNotEmpty;
    return MediaQuery.withClampedTextScaling(
      // The card keeps its shape, so its words grow only a little.
      maxScaleFactor: 1.15,
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: square ? null : BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: const Alignment(-0.4, -1),
            end: const Alignment(0.4, 1),
            colors: [Color.lerp(base, _white, 0.12)!, base, Color.lerp(base, const Color(0xFF000000), 0.38)!],
            stops: const [0, 0.38, 1],
          ),
        ),
        foregroundDecoration: square
            ? null
            : BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _white.withValues(alpha: 0.22)),
              ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: RosettePainter(
                    centreFromTopRight: Offset(width / 2, _plateTop + _plate / 2),
                    scale: 1.12,
                    wide: true,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: 18,
              height: 48,
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(color: Color(0x33FFFFFF), shape: BoxShape.circle),
                    child: const Icon(Icons.account_balance_outlined, size: 20, color: _white),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          named ? account.bankName! : account.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LoopdType.heading.copyWith(color: _white),
                        ),
                        if (named)
                          Text(
                            account.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.caption.copyWith(color: _white, fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: (width - _plate) / 2,
              top: _plateTop,
              width: _plate,
              height: _plate,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [BoxShadow(color: Color(0x38000000), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: Center(child: plate ?? const _EmptyPlate()),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: _plateTop + _plate + 14,
              bottom: 14,
              child: Center(child: foot),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlate extends StatelessWidget {
  const _EmptyPlate();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.qr_code_2_rounded, size: 150, color: Color(0xFFD5D8E0)),
      const SizedBox(height: 8),
      Text('Your QR appears here', style: LoopdType.small.copyWith(color: const Color(0xFF434A58))),
    ],
  );
}

/// The QR that pays [upiId], in round dots, with the foil seal in its
/// middle. It has the strongest error correction, as the seal covers a small
/// part of it.
class UpiQr extends StatelessWidget {
  const UpiQr({required this.upiId, required this.name, required this.ink, super.key});

  static const size = 226.0;

  final String upiId;
  final String? name;
  final Color ink;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'QR code to pay $upiId',
    image: true,
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _DotsPainter(upiPayText(upiId, name: name), ink)),
            ),
          ),
          HoloSeal(ink: ink),
        ],
      ),
    ),
  );
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.text, this.ink);

  final String text;
  final Color ink;
  late final _code = QrImage(QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.H));

  @override
  void paint(Canvas canvas, Size size) {
    final count = _code.moduleCount;
    final cell = size.width / count;
    final fill = Paint()..color = ink;
    bool finder(int x, int y) => (x < 7 && (y < 7 || y >= count - 7)) || (x >= count - 7 && y < 7);
    final middle = size.center(Offset.zero);
    const clear = HoloSeal.size / 2 + 4;
    final dots = Path();
    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (!_code.isDark(y, x) || finder(x, y)) continue;
        final centre = Offset(x + 0.5, y + 0.5) * cell;
        if ((centre - middle).distance < clear) continue;
        dots.addOval(Rect.fromCircle(center: centre, radius: cell * 0.46));
      }
    }
    canvas.drawPath(dots, fill);
    for (final (x, y) in [(0, 0), (count - 7, 0), (0, count - 7)]) {
      Rect box(double inset) =>
          Rect.fromLTWH((x + inset) * cell, (y + inset) * cell, (7 - 2 * inset) * cell, (7 - 2 * inset) * cell);
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(box(0.5), Radius.circular(cell * 1.9)),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell,
        )
        ..drawRRect(RRect.fromRectAndRadius(box(2), Radius.circular(cell)), fill);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => oldDelegate.text != text || oldDelegate.ink != ink;
}

/// Turns its card over when it comes in, and again for another [side]; then
/// light passes over it twice (mockup 36c). A swipe to it only brings the
/// light, each time it comes to the [front].
class PayCardTurn extends StatefulWidget {
  const PayCardTurn({required this.side, required this.front, required this.still, required this.child, super.key});

  final Object side;

  /// It is the card in the middle, not a neighbour waiting at the edge.
  final bool front;

  /// Reduced motion: it is just there.
  final bool still;
  final Widget child;

  @override
  State<PayCardTurn> createState() => _PayCardTurnState();
}

class _PayCardTurnState extends State<PayCardTurn> with SingleTickerProviderStateMixin {
  static const _turn = 800;
  static const _shine = 1250;
  static const _rest = 2500;
  static const _total = _turn + 2 * (_shine + _rest);

  late final _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(PayCardTurn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.side != widget.side) {
      _play();
    } else if (oldWidget.front != widget.front) {
      _play(from: _turn / _total);
    }
  }

  void _play({double from = 0}) {
    if (widget.still || !widget.front) {
      _show.value = 1;
    } else {
      _show.forward(from: from);
    }
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _show,
    builder: (context, card) {
      final ms = _show.value * _total;
      final turned = const Cubic(0.2, 1.1, 0.3, 1).transform((ms / _turn).clamp(0, 1));
      final light = ms < _turn || _show.isCompleted
          ? 1.0
          : math.min(1, (ms - _turn) % (_shine + _rest) / _shine).toDouble();
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 1 / 900)
          ..rotateY(82 / 180 * math.pi * (1 - turned)),
        child: Stack(
          children: [
            card!,
            if (light < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: CustomPaint(painter: _LightPainter(Curves.easeInOut.transform(light))),
                  ),
                ),
              ),
          ],
        ),
      );
    },
    child: widget.child,
  );
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.at);

  final double at;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width * 0.28;
    final band = Rect.fromLTWH(-1.6 * wide + at * (size.width + 3.2 * wide), 0, wide, size.height);
    canvas
      ..save()
      ..skew(-0.32, 0)
      ..translate(size.height * 0.16, 0)
      ..drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            colors: [_white.withValues(alpha: 0), _white.withValues(alpha: 0.28), _white.withValues(alpha: 0)],
          ).createShader(band),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) => oldDelegate.at != at;
}
