import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/features/tickets/presentation/ticket_tone.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return x > y ? x / y : y / x;
}

void main() {
  Trip trip(TripKind kind, int? minute) => Trip(
    id: 'x',
    kind: kind,
    planned: false,
    from: 'Chennai',
    to: 'Trichy',
    date: DateTime(2026, 11, 19),
    departMinute: minute,
  );

  // Owner, 1 Jan 2027: what is around a ticket takes the ticket's colour.
  for (final (theme, c) in [('dark', LoopdColors.dark), ('light', LoopdColors.light)]) {
    test('every ticket has its own readable colours, $theme', () {
      final trips = [
        trip(TripKind.bus, 22 * 60),
        trip(TripKind.train, 7 * 60),
        trip(TripKind.train, 15 * 60),
        trip(TripKind.train, 23 * 60),
      ];
      final tones = [for (final trip in trips) ticketTone(c, trip)];
      expect({for (final tone in tones) tone.solid}, hasLength(4));
      expect(ticketTone(c, trip(TripKind.train, null)), tones.last, reason: 'no time is the night ticket');
      for (final tone in tones) {
        expect(tone.accent, isNot(c.travel));
        expect(_contrast(onTicketSolid, tone.solid), greaterThanOrEqualTo(4.5));
        for (final behind in [c.background, c.surface, Color.alphaBlend(tone.tint, c.background)]) {
          expect(_contrast(tone.accent, behind), greaterThanOrEqualTo(4.5), reason: '${tone.accent}');
        }
      }
    });
  }
}
