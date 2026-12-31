import 'package:flutter/material.dart';

import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'ticket_page.dart' show TicketPage;
import 'tickets_parts.dart';

const _white = Color(0xFFFFFFFF);

/// A ticket's paper: round corners, and a round cut on each side at [cut].
/// The cuts are part of its shape, and nothing outlines it, so no line runs
/// across them (owner, 28 Dec 2026).
Path ticketShape(Size size, double cut) {
  const radius = 13.0;
  return Path.combine(
    PathOperation.difference,
    Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(LoopdRadius.cardLarge))),
    Path()
      ..addOval(Rect.fromCircle(center: Offset(0, cut), radius: radius))
      ..addOval(Rect.fromCircle(center: Offset(size.width, cut), radius: radius)),
  );
}

/// The height of the line between a ticket's two halves inside its [paper],
/// wherever the text above puts it. Known once both are laid out.
double ticketCut(GlobalKey paper, GlobalKey line) => (line.currentContext!.findRenderObject()! as RenderBox)
    .localToGlobal(Offset.zero, ancestor: paper.currentContext!.findRenderObject())
    .dy;

/// A train's or a bus's paper: its colours from top to bottom, cut on each
/// side where [top] meets [bottom]. No line runs between the cuts (owner, 1
/// Jan 2027). [scene] draws behind both, told where the cut is.
class TicketPaper extends StatefulWidget {
  const TicketPaper({
    required this.colours,
    required this.stops,
    required this.top,
    required this.bottom,
    this.scene,
    super.key,
  });

  final List<Color> colours;
  final List<double> stops;
  final Widget top;
  final Widget bottom;
  final void Function(Canvas canvas, Size size, double cut)? scene;

  @override
  State<TicketPaper> createState() => _TicketPaperState();
}

class _TicketPaperState extends State<TicketPaper> {
  final _paper = GlobalKey();
  final _cut = GlobalKey();

  @override
  Widget build(BuildContext context) => ClipPath(
    key: _paper,
    clipper: _TicketClipper(_paper, _cut),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.colours,
          stops: widget.stops,
        ),
      ),
      child: CustomPaint(
        painter: switch (widget.scene) {
          final scene? => _ScenePainter(scene, _paper, _cut),
          null => null,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.top,
            SizedBox(key: _cut),
            widget.bottom,
          ],
        ),
      ),
    ),
  );
}

class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper(this.paper, this.cut);

  final GlobalKey paper;
  final GlobalKey cut;

  @override
  Path getClip(Size size) => ticketShape(size, ticketCut(paper, cut));

  // The cut can move when the text above it changes.
  @override
  bool shouldReclip(_TicketClipper old) => true;
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.scene, this.paper, this.cut);

  final void Function(Canvas canvas, Size size, double cut) scene;
  final GlobalKey paper;
  final GlobalKey cut;

  @override
  void paint(Canvas canvas, Size size) => scene(canvas, size, ticketCut(paper, cut));

  // The cut can move when the text above it changes.
  @override
  bool shouldRepaint(_ScenePainter old) => true;
}

/// "Train 12653" or "Bus · SETC", and how the booking stands.
class TicketKicker extends StatelessWidget {
  const TicketKicker({required this.text, required this.status, super.key});

  final String text;
  final String status;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LoopdType.small.copyWith(color: _white, fontWeight: FontWeight.w800),
        ),
      ),
      const SizedBox(width: LoopdSpace.sm),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: const Color(0x47000000), borderRadius: BorderRadius.circular(999)),
        child: Text(status, style: LoopdType.caption.copyWith(color: _white)),
      ),
    ],
  );
}

/// The dashes from one place to the other.
class RouteDashes extends CustomPainter {
  const RouteDashes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xBFFFFFFF)
      ..strokeWidth = size.height;
    for (var x = 0.0; x + 5 <= size.width; x += 9) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + 5, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(RouteDashes old) => false;
}

/// When it arrives, or a dashed "+ Arrival time" until it is known.
class ArrivalTime extends StatelessWidget {
  const ArrivalTime({required this.trip, required this.onTap, required this.style, super.key});

  final Trip trip;
  final VoidCallback onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final arrive = trip.arriveMinute;
    return LoopdPressable(
      key: TicketPage.arrivalKey,
      onTap: onTap,
      label: arrive == null ? 'Add the arrival time' : 'Arrives ${departText(arrive)}, change',
      child: arrive != null
          ? Text(departText(arrive), style: style)
          : CustomPaint(
              painter: LoopdDashedBorder(_white.withValues(alpha: 0.75), null),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text('+ Arrival time', style: LoopdType.caption.copyWith(color: _white)),
              ),
            ),
    );
  }
}

/// A darker box on the paper, for what is printed small.
class TicketBox extends StatelessWidget {
  const TicketBox({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: const Color(0x47000000), borderRadius: BorderRadius.circular(16)),
    child: child,
  );
}

/// One thing the ticket says, under its name.
class TicketFact extends StatelessWidget {
  const TicketFact(this.name, this.value, {this.code = false, this.wraps = false, super.key});

  final String name;
  final String value;

  /// A PNR, in the code font.
  final bool code;

  /// A long value goes on to the next line; others shrink to fit.
  final bool wraps;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      value,
      style: code
          ? LoopdType.code.copyWith(color: _white, fontSize: 17, fontWeight: FontWeight.w600)
          : LoopdType.bodyStrong.copyWith(color: _white),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: LoopdType.caption.copyWith(color: _white)),
        const SizedBox(height: 2),
        if (wraps) text else FittedBox(fit: BoxFit.scaleDown, child: text),
      ],
    );
  }
}
