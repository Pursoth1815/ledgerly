import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr/qr.dart';

import '../../../core/ledger/rupees.dart';
import '../../../core/platform/ticket_files.dart';
import '../../../core/shows/show_types.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'tickets_parts.dart';

/// A ticket's colours, the same in both themes, by the app it was booked in:
/// BookMyShow's red, from the picture the owner sent (28 Dec 2026), and
/// District's purple. Nothing else about a ticket depends on its app.
class _Colours {
  const _Colours({required this.paper, required this.box, required this.total, required this.seat});

  factory _Colours.of(ShowTicket show) => switch (show.app) {
    ShowApp.bookMyShow => _red,
    ShowApp.district => _purple,
  };

  final List<Color> paper;
  final Color box;
  final Color total;

  /// A recliner's footrest, its lit side, its shaded side, and what is
  /// written and drawn on it.
  final (Color, Color, Color, Color) seat;

  static const _red = _Colours(
    paper: [Color(0xFFBF3238), Color(0xFFB3242D), Color(0xFF7E1A22)],
    box: Color(0x73460610),
    total: Color(0xFF4C0F20),
    seat: (Color(0xFFFFE1DE), Color(0xFFF0797B), Color(0xFFA81F2A), Color(0xFF6E1019)),
  );
  static const _purple = _Colours(
    paper: [Color(0xFF7C3AED), Color(0xFF5B21B6), Color(0xFF2E1065)],
    box: Color(0x73180640),
    total: Color(0xFF1E0B4B),
    seat: (Color(0xFFEFE7FF), Color(0xFFA78BFA), Color(0xFF6D35DB), Color(0xFF3A1486)),
  );
}

const _ink = Color(0xFFFFFFFF);

/// The colours of [show]'s paper, for a plain card that stands for it.
LinearGradient showGradient(ShowTicket show) {
  final paper = _Colours.of(show).paper;
  return LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [paper.first, paper.last]);
}

/// The app's name, as its ticket prints it.
String showAppName(ShowApp app) => switch (app) {
  ShowApp.bookMyShow => 'BookMyShow',
  ShowApp.district => 'District',
};

const _pad = 18.0;

TextStyle _mono(double size) => LoopdType.code.copyWith(
  color: _ink,
  fontSize: size,
  fontWeight: FontWeight.w700,
  height: 1.3,
  fontFeatures: const [FontFeature.tabularFigures()],
);

TextStyle _sans(double size, [FontWeight weight = FontWeight.w600]) =>
    LoopdType.caption.copyWith(color: _ink, fontSize: size, fontWeight: weight, height: 1.35);

/// "Sat, 2 Jan". No year: a show is booked at most weeks ahead.
String _day(ShowTicket show) => tripDay(show.day, show.day);

/// A label over its value, as in the ticket's soft boxes.
Widget _fact(String label, Widget value, {bool end = false}) => Column(
  crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(label, maxLines: 1, style: _sans(12).copyWith(color: _ink.withValues(alpha: 0.86))),
    const SizedBox(height: 3),
    FittedBox(fit: BoxFit.scaleDown, alignment: end ? Alignment.centerRight : Alignment.centerLeft, child: value),
  ],
);

Widget _softBox(Color color, Widget child) => Container(
  constraints: const BoxConstraints(minHeight: 62),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
  child: child,
);

/// "GOLD F7, F8", or null when the email gave neither.
String? showSeats(ShowTicket show) {
  final text = [?show.seatClass, if (show.seats.isNotEmpty) show.seats.join(', ')].join(' ');
  return text.isEmpty ? null : text;
}

String _spoken(ShowTicket show, DateTime now) => [
  show.title,
  ?show.certificate,
  ?show.language,
  ?show.format,
  '${tripDay(show.day, now)} at ${departText(show.startMinute)}',
  show.venue,
  ?show.screen,
  ?showSeats(show),
].join(', ');

/// A show's full ticket (mockup 29, then 29g): the movie's picture, what,
/// where and when, then the QR code or the seats, the booking ID and the
/// total.
class ShowTicketView extends StatelessWidget {
  const ShowTicketView({required this.show, this.clock = DateTime.now, super.key});

  final ShowTicket show;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) => _Paper(
    colours: _Colours.of(show),
    label: '${_spoken(show, clock())}, booking ID ${show.bookingId}',
    top: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(show: show),
        const SizedBox(height: LoopdSpace.lg),
        _When(show: show),
      ],
    ),
    // An email that doesn't say what its QR holds has the seats instead.
    bottom: show.qrText == null ? _SeatsBelow(show: show) : _QrBelow(show: show),
  );
}

/// The ticket's lower half with a QR code: the code, and what the cinema
/// checks beside it.
class _QrBelow extends StatelessWidget {
  const _QrBelow({required this.show});

  final ShowTicket show;

  @override
  Widget build(BuildContext context) {
    final seats = showSeats(show);
    final colours = _Colours.of(show);
    Widget box(Color color, Widget child) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
      child: child,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: _QrTile(text: show.qrText!),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (show.screen != null || seats != null)
                  box(
                    colours.box,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (show.screen case final screen?) Text(screen.toUpperCase(), style: _mono(14)),
                        if (seats != null) Text(seats.toUpperCase(), style: _mono(12)),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: LoopdSpace.xs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('ID: ${show.bookingId}', maxLines: 1, style: _mono(12)),
                  ),
                ),
                if (show.totalPaise case final total?)
                  box(
                    colours.total,
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Text('TOTAL', style: _mono(12)),
                          const SizedBox(width: LoopdSpace.lg),
                          Text(formatRupees(total), style: _sans(12, FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The lower half with no QR code (29g): the screen, a recliner for each
/// seat, then the booking ID and the total.
class _SeatsBelow extends StatelessWidget {
  const _SeatsBelow({required this.show});

  final ShowTicket show;

  @override
  Widget build(BuildContext context) {
    final colours = _Colours.of(show);
    final ShowTicket(:screen, :seatClass, :seats) = show;
    final place = [?show.screenNumber, ?seatClass].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (place.isNotEmpty || seats.isNotEmpty) ...[
          // Many seats go under the screen, on as many lines as they need.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 14,
            children: [
              if (place.isNotEmpty)
                _fact(screen == null ? 'Class' : 'Screen', Text(place, style: _sans(17, FontWeight.w800))),
              if (seats.isNotEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final seat in seats)
                      CustomPaint(size: const Size(58, 54), painter: _SeatPainter(seat, colours.seat)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: LoopdSpace.lg),
        ],
        _softBox(
          colours.total,
          // With large text the total goes under the ID.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: LoopdSpace.lg,
            runSpacing: 10,
            children: [
              _fact('Booking ID', Text(show.bookingId, maxLines: 1, style: _mono(18))),
              if (show.totalPaise case final total?)
                _fact('Total', Text(formatRupees(total), style: _sans(17, FontWeight.w800)), end: true),
            ],
          ),
        ),
      ],
    );
  }
}

/// A cinema recliner from the front, with its [seat] number on the footrest
/// (owner, 28 Dec 2026).
class _SeatPainter extends CustomPainter {
  const _SeatPainter(this.seat, this.colours);

  final String seat;
  final (Color, Color, Color, Color) colours;

  @override
  void paint(Canvas canvas, Size size) {
    final (light, mid, dark, ink) = colours;
    canvas
      ..save()
      ..scale(size.width / 64);
    void block(double x, double y, double width, double height, double radius, Paint paint) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, width, height), Radius.circular(radius)), paint);
    final side = Paint()..color = dark;
    const back = Rect.fromLTWH(14, 2, 36, 34);
    final shade = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [mid, dark],
    ).createShader(back);
    block(14, 2, 36, 34, 10, Paint()..shader = shade);
    final seam = Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(18, 13), const Offset(46, 13), seam)
      ..drawLine(const Offset(18, 22), const Offset(46, 22), seam);
    block(14, 28, 36, 13, 5, side);
    for (final x in const [3.0, 49.0]) {
      block(x, 20, 12, 29, 6, side);
      canvas
        ..drawCircle(Offset(x + 6, 26), 3, Paint()..color = ink)
        ..drawCircle(
          Offset(x + 6, 26),
          3,
          Paint()
            ..color = const Color(0xFFF2C66D)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
    }
    block(12, 38, 40, 19, 7, Paint()..color = light);
    final text = TextPainter(
      text: TextSpan(
        text: seat,
        style: LoopdType.caption.copyWith(color: ink, fontSize: 14, fontWeight: FontWeight.w800, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // A long number is drawn smaller, inside the footrest.
    final fit = math.min(1, 36 / text.width).toDouble();
    canvas
      ..translate(32, 47.5)
      ..scale(fit);
    text
      ..paint(canvas, Offset(-text.width / 2, -text.height / 2))
      ..dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SeatPainter old) => old.seat != seat || old.colours != colours;
}

/// An upcoming show in Tickets (mockup 29b): the ticket's top, with when it
/// is and the seats below the cut.
class ShowPass extends StatelessWidget {
  const ShowPass({required this.show, required this.now, super.key});

  final ShowTicket show;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final seats = showSeats(show);
    return _Paper(
      colours: _Colours.of(show),
      label: '${_spoken(show, now)}, ${awayText(show.day, now)}',
      top: _Head(show: show),
      bottom: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${_day(show)} · ${departText(show.startMinute)}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: ' · ${awayText(show.day, now)}'),
                ],
              ),
              style: _sans(13),
            ),
          ),
          if (seats != null) ...[
            const SizedBox(width: 10),
            // Many seats never push the day out.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                seats,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: _sans(13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The movie's name, what it is and where: beside its picture when there is
/// one, and across the whole ticket over a film strip when there is none
/// (29e, option A).
class _Head extends ConsumerStatefulWidget {
  const _Head({required this.show});

  final ShowTicket show;

  @override
  ConsumerState<_Head> createState() => _HeadState();
}

class _HeadState extends ConsumerState<_Head> {
  Future<Uint8List?>? _picture;

  @override
  void initState() {
    super.initState();
    _picture = _open();
  }

  @override
  void didUpdateWidget(_Head old) {
    super.didUpdateWidget(old);
    if (old.show.picture != widget.show.picture) _picture = _open();
  }

  Future<Uint8List?>? _open() {
    final picture = widget.show.picture;
    if (picture == null) return null;
    // Kept for as long as the ticket is on screen; a failure is no picture.
    return ref
        .read(ticketFilesProvider)
        .open(picture, 480)
        .then<Uint8List?>((pages) => pages.firstOrNull)
        .catchError((Object _) => null);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _picture,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null && snapshot.connectionState != ConnectionState.waiting) {
        return CustomPaint(painter: const _FilmPainter(), child: _words(context, wide: true));
      }
      // Smaller when the owner's text is large, so the name keeps its room.
      final size = const Size(112, 132) / MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5);
      final blank = ColoredBox(color: _Colours.of(widget.show).box);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox.fromSize(
              size: size,
              child: bytes == null
                  ? blank
                  : Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      cacheHeight: (size.height * MediaQuery.devicePixelRatioOf(context) * 1.5).round(),
                      gaplessPlayback: true,
                      errorBuilder: (context, _, _) => blank,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: _words(context, wide: false)),
        ],
      );
    },
  );

  Widget _words(BuildContext context, {required bool wide}) {
    final show = widget.show;
    final box = _Colours.of(show).box;
    final chips = [?show.certificate, ?show.language, ?show.format];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(showAppName(show.app), style: _sans(12, FontWeight.w800)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          show.title.toUpperCase(),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          // Large already, so it grows less with the owner's text size.
          textScaler: wide ? MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1) : null,
          style: LoopdType.title.copyWith(color: _ink, fontSize: wide ? 30 : 19, height: wide ? 1.15 : 1.2),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: LoopdSpace.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final chip in chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: box, borderRadius: BorderRadius.circular(7)),
                  child: Text(chip, style: _sans(12, FontWeight.w700)),
                ),
            ],
          ),
        ],
        const SizedBox(height: LoopdSpace.sm),
        Text(show.place, maxLines: 3, overflow: TextOverflow.ellipsis, style: _sans(12)),
      ],
    );
  }
}

/// A faint film strip across the ticket's top right corner, behind the name.
class _FilmPainter extends CustomPainter {
  const _FilmPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // It fills the paper around the words too, down to the line under them.
    final area = Rect.fromLTRB(-_pad, -_pad, size.width + _pad, size.height + _pad);
    final strip = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(const Rect.fromLTWH(0, 0, 86, 420));
    void hole(double x, double y, double width, double height, double radius) =>
        strip.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, width, height), Radius.circular(radius)));
    for (var y = 6.0; y < 410; y += 16) {
      hole(5, y, 9, 7, 2);
      hole(72, y, 9, 7, 2);
    }
    for (var y = 4.0; y < 380; y += 44) {
      hole(20, y, 46, 36, 4);
    }
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndCorners(area, topRight: const Radius.circular(LoopdRadius.cardLarge)))
      ..translate(area.right - 88, area.top - 30)
      ..rotate(math.pi / 10)
      ..drawPath(strip, Paint()..color = _ink.withValues(alpha: 0.13))
      ..restore();
  }

  @override
  bool shouldRepaint(_FilmPainter old) => false;
}

/// The day, the time and how many tickets, in one soft box.
class _When extends StatelessWidget {
  const _When({required this.show});

  final ShowTicket show;

  @override
  Widget build(BuildContext context) {
    final value = _sans(17, FontWeight.w800);
    return _softBox(
      _Colours.of(show).box,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Always the date, never "today": a ticket is shown to others.
          Expanded(flex: 17, child: _fact('Date', Text(_day(show), style: value))),
          const SizedBox(width: 10),
          Expanded(flex: 10, child: _fact('Time', Text(departText(show.startMinute), style: value))),
          if (show.tickets case final count?) ...[
            const SizedBox(width: 10),
            _fact('Tickets', Text('$count', style: value)),
          ],
        ],
      ),
    );
  }
}

/// The QR code, worked out on the phone, on white with the quiet edge a
/// scanner needs.
class _QrTile extends StatelessWidget {
  const _QrTile({required this.text});

  final String text;

  /// About how wide it is: a whole number of screen pixels for each module,
  /// so every edge is sharp.
  static const _size = 124.0;

  /// Clear modules on each side. The standard asks for four; two still scans,
  /// and the owner wanted a narrower edge (28 Dec 2026).
  static const _quiet = 2;

  @override
  Widget build(BuildContext context) {
    final code = QrImage(QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M));
    final pixels = MediaQuery.devicePixelRatioOf(context);
    final across = code.moduleCount + _quiet * 2;
    final module = (_size * pixels / across).round() / pixels;
    return Semantics(
      label: 'QR code',
      image: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(12)),
        child: CustomPaint(size: Size.square(module * across), painter: _QrPainter(text, code, module, _quiet)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.text, this.code, this.module, this.quiet);

  final String text;
  final QrImage code;
  final double module;
  final int quiet;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Path();
    for (var row = 0; row < code.moduleCount; row++) {
      for (var column = 0; column < code.moduleCount; column++) {
        if (code.isDark(row, column)) {
          dark.addRect(Rect.fromLTWH((quiet + column) * module, (quiet + row) * module, module, module));
        }
      }
    }
    canvas.drawPath(
      dark,
      Paint()
        ..color = const Color(0xFF000000)
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.text != text || old.module != module;
}

/// The ticket's paper, with a round cut on each side between [top] and
/// [bottom]. The cuts are part of its shape, and nothing outlines it, so no
/// line runs across them (owner, 28 Dec 2026).
class _Paper extends StatefulWidget {
  const _Paper({required this.label, required this.colours, required this.top, required this.bottom});

  final String label;
  final _Colours colours;
  final Widget top;
  final Widget bottom;

  @override
  State<_Paper> createState() => _PaperState();
}

class _PaperState extends State<_Paper> {
  final _paper = GlobalKey();
  final _cut = GlobalKey();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.label,
    child: ExcludeSemantics(
      child: CustomPaint(
        key: _paper,
        painter: _PaperPainter(_paper, _cut, widget.colours.paper),
        child: Padding(
          padding: const EdgeInsets.all(_pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.top,
              const SizedBox(height: _pad),
              CustomPaint(key: _cut, size: const Size.fromHeight(2), painter: const _DashPainter()),
              const SizedBox(height: _pad),
              widget.bottom,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Short dashes between the two halves, clear of the round cuts.
class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = _ink.withValues(alpha: 0.6)
      ..strokeWidth = size.height;
    for (var x = 0.0; x < size.width; x += 15) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(math.min(x + 8, size.width), size.height / 2), ink);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.paper, this.cut, this.colours);

  final List<Color> colours;
  final GlobalKey paper;

  /// The line between the two halves: the cuts are at its height, wherever
  /// the text above puts it.
  final GlobalKey cut;

  static const _radius = 13.0;

  @override
  void paint(Canvas canvas, Size size) {
    final line = cut.currentContext!.findRenderObject()! as RenderBox;
    final y = line.localToGlobal(Offset.zero, ancestor: paper.currentContext!.findRenderObject()).dy + 1;
    final bounds = Offset.zero & size;
    final shape = Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(LoopdRadius.cardLarge))),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(0, y), radius: _radius))
        ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: _radius)),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colours,
          stops: const [0, 0.45, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.colours != colours;
}
