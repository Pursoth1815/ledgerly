import 'package:flutter/material.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/travel/travel_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Thu 19 Nov", or "Thu 19 Nov 2027" in another year than [now]'s.
String tripDay(DateTime day, DateTime now) =>
    '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}${day.year == now.year ? '' : ' ${day.year}'}';

/// "19 Nov", or "19 Nov 2025" in another year than [now]'s.
String shortTripDay(DateTime day, DateTime now) =>
    '${day.day} ${_months[day.month - 1]}${day.year == now.year ? '' : ' ${day.year}'}';

/// "today", "tomorrow", "in 4 days", "yesterday" or "6 days ago".
String awayText(DateTime day, DateTime now) {
  final days = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return switch (days) {
    0 => 'today',
    1 => 'tomorrow',
    -1 => 'yesterday',
    > 1 => 'in $days days',
    _ => '${-days} days ago',
  };
}

/// A departure time as tickets print it: "23:30".
String departText(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// When a journey notification comes: "Thu 21:30".
String weekdayTime(DateTime at) => '${_weekdays[at.weekday - 1]} ${departText(at.hour * 60 + at.minute)}';

/// A reminder time: "8:00 am".
String reminderText(int minute) {
  final hour = minute ~/ 60;
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  return '$twelve:${(minute % 60).toString().padLeft(2, '0')} ${hour < 12 ? 'am' : 'pm'}';
}

/// Why the book-by reminder comes when it does, while its time is not changed.
String opensText(TripKind kind, TripQuota? quota, TatkalClass? tatkalClass) => switch ((kind, quota, tatkalClass)) {
  (TripKind.bus, _, _) => 'When bus booking opens',
  (TripKind.train, TripQuota.tatkal, TatkalClass.nonAc) => '10 minutes before Tatkal Non-AC booking opens',
  (TripKind.train, TripQuota.tatkal, _) => '10 minutes before Tatkal AC booking opens',
  (TripKind.train, _, _) => 'When train booking opens',
};

/// The book-by reminder in a sentence: "A reminder at 8:00 am, when train
/// booking opens", or the time the owner picked and the Tatkal class.
String bookByReminderText(Trip trip) {
  final minute = trip.remindMinute;
  if (minute == null) return '';
  final usual = bookingRemindMinute(trip.kind, quota: trip.quota, tatkalClass: trip.tatkalClass);
  final when = 'A reminder at ${reminderText(minute)}';
  if (minute == usual) {
    return '$when, ${opensText(trip.kind, trip.quota, trip.tatkalClass).replaceFirst('When', 'when')}';
  }
  return switch (trip.tatkalClass) {
    TatkalClass.ac when trip.quota == TripQuota.tatkal => '$when · Tatkal AC',
    TatkalClass.nonAc when trip.quota == TripQuota.tatkal => '$when · Tatkal Non-AC',
    _ => when,
  };
}

/// "SL · S7 / 80" for a train, "Seat 14" for a bus; null when nothing is
/// known.
String? seatText(Trip trip) {
  if (trip.kind == TripKind.bus) return trip.seat == null ? null : 'Seat ${trip.seat}';
  final place = [?trip.coach, ?trip.seat, ?trip.berth].join(' / ');
  final parts = [?trip.travelClass, if (place.isNotEmpty) place];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The train or the bus, drawn from the mockups' paths (24 by 24, 2 px
/// stroke), so the two are easy to tell apart.
class TripIcon extends StatelessWidget {
  const TripIcon({required this.kind, required this.color, this.size = 24, super.key});

  final TripKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _TripIconPainter(kind, color)),
  );
}

class _TripIconPainter extends CustomPainter {
  _TripIconPainter(this.kind, this.color);

  final TripKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    Path line(double x1, double y1, double x2, double y2) => Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y2);
    final (paths, dots) = switch (kind) {
      // A narrow carriage on angled legs.
      TripKind.train => (
        [
          Path()..addRRect(RRect.fromLTRBR(6, 3, 18, 17, const Radius.circular(3))),
          line(6, 10, 18, 10),
          line(9, 21, 10.5, 17),
          line(15, 21, 13.5, 17),
        ],
        const [Offset(9.5, 13.5), Offset(14.5, 13.5)],
      ),
      // A wide body on two wheels.
      TripKind.bus => (
        [
          Path()..addRRect(RRect.fromLTRBR(4, 3, 20, 18, const Radius.circular(3))),
          line(4, 11, 20, 11),
          line(8, 6, 16, 6),
          line(8, 18, 8, 21),
          line(16, 18, 16, 21),
        ],
        const [Offset(8, 14.5), Offset(16, 14.5)],
      ),
    };
    for (final path in paths) {
      canvas.drawPath(path, stroke);
    }
    for (final dot in dots) {
      canvas.drawCircle(dot, 0.8, fill);
    }
  }

  @override
  bool shouldRepaint(_TripIconPainter oldDelegate) => oldDelegate.kind != kind || oldDelegate.color != color;
}

/// The train or bus in a rounded square.
class TripGlyph extends StatelessWidget {
  const TripGlyph({
    required this.kind,
    required this.background,
    required this.foreground,
    this.size = 34,
    this.radius = 11,
    super.key,
  });

  /// Null for a show, which gets a ticket.
  final TripKind? kind;
  final Color background;
  final Color foreground;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: switch (kind) {
        final kind? => TripIcon(kind: kind, color: foreground, size: size * 0.56),
        null => Icon(Icons.confirmation_number_outlined, color: foreground, size: size * 0.56),
      },
    ),
  );
}

/// A pill to pick one of two, outlined in the Travel colour when chosen
/// (mockup T1: "I have a ticket", General, AC).
class TripChoice extends StatelessWidget {
  const TripChoice({required this.label, required this.selected, required this.onTap, super.key});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      selected: selected,
      label: label,
      child: Container(
        height: LoopdSize.minTouch,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
        decoration: BoxDecoration(
          color: selected ? c.travelTint : null,
          borderRadius: BorderRadius.circular(LoopdRadius.pill),
          border: Border.all(color: selected ? c.travel : c.line, width: 1.5),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LoopdType.small.copyWith(color: c.textPrimary),
        ),
      ),
    );
  }
}

/// Two [TripChoice]s side by side.
class TripChoices<T> extends StatelessWidget {
  const TripChoices({required this.choices, required this.selected, required this.onChanged, super.key});

  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, (value, label)) in choices.indexed) ...[
        if (i > 0) const SizedBox(width: LoopdSpace.sm),
        Expanded(
          child: TripChoice(label: label, selected: value == selected, onTap: () => onChanged(value)),
        ),
      ],
    ],
  );
}

/// A full-width pill with a tinted fill, such as the red "Delete planned
/// trip" (mockup T3).
class TintButton extends StatelessWidget {
  const TintButton({required this.label, required this.color, required this.tint, required this.onTap, super.key});

  final String label;
  final Color color;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LoopdPressable(
    onTap: onTap,
    label: label,
    child: Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Container(
        height: LoopdSize.button,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(LoopdRadius.pill)),
        child: Text(label, style: LoopdType.label.copyWith(color: color)),
      ),
    ),
  );
}

/// "Ticket PDF · 2 pages", or "Ticket photo" (mockup T1).
String ticketFileText(TicketFile file) => switch (file.kind) {
  TicketFileKind.pdf => 'Ticket PDF · ${file.pages} ${file.pages == 1 ? 'page' : 'pages'}',
  TicketFileKind.image => 'Ticket photo',
};

/// What to tell the owner when a ticket file cannot be kept or opened.
String ticketFileFailureText(FileFailure failure) => switch (failure) {
  FileFailure.unsupported => 'Pick a PDF or a photo of the ticket.',
  FileFailure.tooBig => 'That file is over 20 MB. Pick a smaller one.',
  FileFailure.unreadable => "That file can't be opened. If the PDF has a password, save a copy without one.",
  FileFailure.missing => 'The ticket file is not on this phone. Attach it again from Edit.',
  FileFailure.keystoreUnavailable => "The phone's key store did not answer. Try again.",
};

/// Shown while a picked ticket file is encrypted into Loopd (owner, 7 Dec
/// 2026: a loader while it is added).
class TicketFileLoading extends StatelessWidget {
  const TicketFileLoading({this.colour, this.tint, super.key});

  /// The ticket's own, on its page; the tab's purple when null.
  final Color? colour;
  final Color? tint;

  static const text = 'Adding the ticket, kept encrypted…';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      label: text,
      child: ExcludeSemantics(
        child: Container(
          height: LoopdSize.button,
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
          decoration: BoxDecoration(
            color: tint ?? c.travelTint,
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: colour ?? c.travel),
              ),
              const SizedBox(width: LoopdSpace.md),
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: LoopdType.label.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
