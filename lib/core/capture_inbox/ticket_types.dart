import '../travel/travel_types.dart';

/// A train or bus ticket read from an SMS, waiting in the Review Inbox's
/// Tickets section (mockups T4 and T5). Only what the SMS said is set.
class TicketDraft {
  const TicketDraft({
    required this.id,
    required this.kind,
    required this.reference,
    required this.receivedAt,
    this.senderCode,
    this.date,
    this.departMinute,
    this.number,
    this.operator,
    this.from,
    this.to,
    this.travelClass,
    this.coach,
    this.seat,
    this.berth,
    this.seatStatus,
    this.extras = const TicketExtras(),
  });

  final String id;
  final TripKind kind;

  /// The PNR, or the bus ticket's reference.
  final String reference;
  final DateTime receivedAt;
  final String? senderCode;

  /// The day it leaves, at local midnight.
  final DateTime? date;

  /// When it leaves, in minutes after midnight.
  final int? departMinute;

  /// The train number, or the bus route.
  final String? number;

  /// The bus operator.
  final String? operator;
  final String? from;
  final String? to;
  final String? travelClass;

  /// The first passenger's coach, seat and berth. A bus has only a seat;
  /// the SMS gives a train's seat number, never its berth (owner, 19 Dec
  /// 2026).
  final String? coach;
  final String? seat;
  final String? berth;

  /// The first passenger's status until a berth is given, such as WL 9.
  final String? seatStatus;

  /// What it adds to the ticket: the chart, boarding, the bus's number,
  /// conductor and platform.
  final TicketExtras extras;

  /// What a ticket needs and the SMS does not say: it is orange in the
  /// Review Inbox and in the sheet (owner, 3 Dec 2026).
  bool get isMissing => from == null || to == null || date == null || departMinute == null;

  /// When it leaves, if the SMS says both the day and the time.
  DateTime? get departsAt => switch ((date, departMinute)) {
    (final day?, final minute?) => DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60),
    _ => null,
  };
}

/// What a pasted or shared ticket message holds (owner, 9 Dec 2026).
/// Reading it saves nothing, and the text is not kept.
class PastedTicket {
  const PastedTicket(this.status, this.draft, {this.joins});

  final PastedTicketStatus status;

  /// What the message says, as its Review Inbox card shows it; its id is
  /// empty.
  final TicketDraft draft;

  /// A bus's journey-day message: the saved ticket with its PNR, which it
  /// adds the bus, conductor and platform to at once.
  final Trip? joins;
}

enum PastedTicketStatus {
  /// A ticket to add.
  found,

  /// Loopd has this message already, by SMS or pasted.
  already,

  /// Its day is over, so it is not added.
  over,
}

/// What adding a pasted ticket did.
enum TicketPasteOutcome {
  /// Not a ticket, already kept, or its day is over: nothing was added.
  none,

  /// It waits in the Review Inbox.
  waiting,

  /// Its bus, conductor and platform were added to a ticket: the saved one
  /// with its PNR, or the one waiting in the Review Inbox.
  added,
}
