import 'package:flutter/material.dart';

import '../../../core/travel/travel_types.dart';
import '../../../design_system/loopd_colors.dart';
import 'bus_ticket.dart';
import 'train_ticket.dart';

/// A ticket's own colours for what is around it, such as Show ticket and Call
/// conductor, instead of the tab's purple (owner, 1 Jan 2027): [solid] is the
/// ticket's own, for a button with white on it; [accent] is the shade for
/// words and icons, readable on the page in both themes, and on [tint].
typedef TicketTone = ({Color solid, Color accent, Color tint});

/// What is written on [TicketTone.solid].
const onTicketSolid = Color(0xFFFFFFFF);

TicketTone ticketTone(LoopdColors c, Trip trip) {
  final (solid, bright) = switch (trip.kind) {
    TripKind.bus => busTone,
    TripKind.train => TrainSky.at(trip.departMinute).tone,
  };
  final look = c.noteColour(bright);
  return (solid: solid, accent: look.accent, tint: look.tint);
}
