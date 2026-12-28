import 'dart:math';

import 'package:drift/drift.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import '../travel/travel_engine.dart';
import '../travel/travel_types.dart';
import 'capture_dao.dart';
import 'capture_types.dart';
import 'ticket_types.dart';

part 'ticket_inbox.g.dart';

final _log = Logger('core.ticket_inbox');

/// Ticket SMS (proposal section 7, mockups T4 and T5). A railway or bus
/// ticket SMS waits in the Review Inbox until it is saved as a ticket, through
/// the travel engine, or deleted: nothing is saved to Tickets on its own.
///
/// The one exception (owner, 3 Dec 2026): a bus operator's journey-day SMS
/// whose PNR matches a saved ticket adds its bus number, conductor's phone
/// and platform to that ticket at once. It changes no time, place or seat.
/// When the booking with that PNR is still waiting in the Review Inbox, they
/// are added to it instead (owner, 9 Dec 2026).
///
/// A ticket message can also be pasted or shared (owner, 9 Dec 2026).
///
/// The message text is never kept: only what was read from it.
class TicketInbox {
  TicketInbox(this._db, this._travel, {DateTime Function()? clock, Random? random})
    : _dao = CaptureDao(_db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final AppDatabase _db;
  final TravelEngine _travel;
  final CaptureDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Reads [messages] and keeps each new ticket SMS. Returns how many came
  /// to the Review Inbox. A message read before, one that is not a ticket, or
  /// a ticket for a day already over is skipped.
  Future<int> ingest(Iterable<IncomingSms> messages) async {
    var waiting = 0;
    var added = 0;
    for (final message in messages) {
      switch (await _ingestOne(message)) {
        case _Kept.waiting:
          waiting++;
        case _Kept.added:
          added++;
        case null:
          break;
      }
    }
    if (waiting > 0 || added > 0) _log.info('tickets waiting=$waiting added=$added');
    return waiting;
  }

  Future<_Kept?> _ingestOne(IncomingSms message) async {
    final parsed = parseTicketSms(address: message.address, body: message.body);
    final from = parsed?.senderCode;
    if (parsed == null || from == null) return null;
    final identity = smsIdentity(from, message.body);
    if (await _dao.hasTicketIdentity(identity)) return null;
    if (_isOver(parsed)) return null;
    return _keep(_row(parsed, identity: identity, senderCode: from, receivedAt: message.receivedAt), parsed);
  }

  bool _isOver(ParsedTicket parsed) {
    final now = _clock();
    return parsed.date?.isBefore(DateTime(now.year, now.month, now.day)) ?? false;
  }

  /// Keeps [row]. A bus's journey-day message is added at once to the
  /// ticket with its PNR: the saved one, or else the booking waiting in the
  /// Review Inbox (owner, 9 Dec 2026). Anything else waits in the Review
  /// Inbox.
  Future<_Kept?> _keep(TicketDraftsCompanion row, ParsedTicket parsed) => _db.transaction(() async {
    if (parsed.kind == TicketSmsKind.busTravelDay) {
      if (await _travel.ticketWithReference(parsed.reference) case final saved?) {
        final kept = await _dao.insertTicket(row.copyWith(status: const Value('added'), tripId: Value(saved.id)));
        if (!kept) return null;
        await _travel.addExtras(saved.id, _extras(parsed), route: parsed.route);
        return _Kept.added;
      }
      if (await _dao.pendingTicketWithReference('bus', parsed.reference) case final booking?) {
        final kept = await _dao.insertTicket(row.copyWith(status: const Value('added')));
        if (!kept) return null;
        // What the journey-day message says replaces what the booking had.
        await _dao.updateTicket(
          booking.id,
          TicketDraftsCompanion(
            vehicle: Value(parsed.vehicle ?? booking.vehicle),
            conductorPhone: Value(parsed.conductorPhone ?? booking.conductorPhone),
            busRoute: Value(parsed.route ?? booking.busRoute),
            platform: Value(parsed.platform ?? booking.platform),
            updatedAt: Value(_now),
          ),
        );
        return _Kept.added;
      }
    }
    return await _dao.insertTicket(row) ? _Kept.waiting : null;
  });

  // --- Pasted tickets ------------------------------------------------------

  /// The longest text read as one ticket message.
  static const pasteMax = 1600;

  /// What pasted [text] holds, for the paste sheet; null when it is not a
  /// ticket. Nothing is saved, and the text is not kept.
  Future<PastedTicket?> readPasted(String text) async {
    final body = text.trim();
    if (body.isEmpty || body.length > pasteMax) return null;
    final parsed = parsePastedTicket(body);
    if (parsed == null) return null;
    final draft = _draftOf(parsed, receivedAt: _clock());
    if (await _isKept(body)) return PastedTicket(PastedTicketStatus.already, draft);
    if (_isOver(parsed)) return PastedTicket(PastedTicketStatus.over, draft);
    final joins = parsed.kind == TicketSmsKind.busTravelDay
        ? await _travel.ticketWithReference(parsed.reference)
        : null;
    return PastedTicket(PastedTicketStatus.found, draft, joins: joins);
  }

  /// Adds the ticket in pasted [text], read again here, so what came by SMS
  /// meanwhile is not added twice.
  Future<TicketPasteOutcome> addPasted(String text) async {
    final body = text.trim();
    if (body.isEmpty || body.length > pasteMax) return TicketPasteOutcome.none;
    final parsed = parsePastedTicket(body);
    if (parsed == null || _isOver(parsed) || await _isKept(body)) return TicketPasteOutcome.none;
    final kept = await _keep(_row(parsed, identity: _pastedIdentity(body), receivedAt: _clock()), parsed);
    _log.info('pasted ticket kept=${kept?.name}');
    return switch (kept) {
      _Kept.waiting => TicketPasteOutcome.waiting,
      _Kept.added => TicketPasteOutcome.added,
      null => TicketPasteOutcome.none,
    };
  }

  /// A pasted message has no sender, so its text alone is its identity. No
  /// SMS has an empty sender, so the two never clash.
  static String _pastedIdentity(String body) => smsIdentity('', body);

  /// Whether [body] was kept before, pasted or by SMS.
  Future<bool> _isKept(String body) async {
    if (await _dao.hasTicketIdentity(_pastedIdentity(body))) return true;
    for (final code in await _dao.ticketSenderCodes()) {
      if (await _dao.hasTicketIdentity(smsIdentity(code, body))) return true;
    }
    return false;
  }

  TicketDraftsCompanion _row(
    ParsedTicket parsed, {
    required String identity,
    required DateTime receivedAt,
    String? senderCode,
  }) {
    final seat = parsed.seats.firstOrNull;
    final now = _now;
    return TicketDraftsCompanion.insert(
      id: _newId(),
      identity: identity,
      source: senderCode == null ? 'paste' : 'sms',
      senderCode: Value(senderCode),
      receivedAt: receivedAt.toUtc().millisecondsSinceEpoch,
      kind: parsed.kind == TicketSmsKind.train ? 'train' : 'bus',
      reference: parsed.reference,
      travelDate: Value(switch (parsed.date) {
        final date? => dayKey(date),
        null => null,
      }),
      departMinute: Value(parsed.departMinute),
      trainNumber: Value(parsed.trainNumber),
      fromPlace: Value(parsed.from),
      toPlace: Value(parsed.to),
      travelClass: Value(parsed.travelClass),
      coach: Value(seat?.coach),
      seat: Value(seat?.seat),
      berth: Value(seat?.berth),
      seatStatus: Value(seat?.status),
      boardingFrom: Value(parsed.boardingFrom),
      chartPrepared: Value(parsed.chartPrepared),
      vehicle: Value(parsed.vehicle),
      conductorPhone: Value(parsed.conductorPhone),
      busRoute: Value(parsed.route),
      platform: Value(parsed.platform),
      status: 'pending',
      createdAt: now,
      updatedAt: now,
    );
  }

  static TicketExtras _extras(ParsedTicket parsed) => TicketExtras(
    chartPrepared: parsed.chartPrepared,
    boardingFrom: parsed.boardingFrom,
    vehicle: parsed.vehicle,
    conductorPhone: parsed.conductorPhone,
    platform: parsed.platform,
  );

  /// The tickets waiting in the Review Inbox, newest first.
  Future<List<TicketDraft>> pending() async => [for (final row in await _dao.pendingTickets()) ticketDraftOf(row)];

  /// Waiting ticket [id]; null once it is saved or deleted.
  Future<TicketDraft?> draft(String id) async {
    final row = await _dao.getTicket(id);
    return row == null || row.status != 'pending' ? null : ticketDraftOf(row);
  }

  /// The saved ticket with the same PNR or reference, which Review changes
  /// instead of adding a second one; null when there is none.
  Future<Trip?> savedFor(TicketDraft draft) => _travel.ticketWithReference(draft.reference);

  /// Saves waiting ticket [id] as [input], all at once: a new ticket, or a
  /// change to the saved ticket [tripId]; what the SMS adds to it; and the
  /// ticket leaves the Review Inbox. Returns the ticket's id.
  Future<String> save(String id, TripInput input, {String? tripId}) => _db.transaction(() async {
    final row = await _dao.getTicket(id);
    if (row == null || row.status != 'pending') throw const TravelException(TravelFailure.notFound);
    final savedId = tripId ?? await _travel.add(input);
    if (tripId != null) await _travel.edit(tripId, input);
    final draft = ticketDraftOf(row);
    await _travel.addExtras(savedId, draft.extras, route: draft.kind == TripKind.bus ? row.busRoute : null);
    await _dao.updateTicket(
      id,
      TicketDraftsCompanion(status: const Value('saved'), tripId: Value(savedId), updatedAt: Value(_now)),
    );
    return savedId;
  });

  /// Saves waiting [draft] just as its SMS says, for a slide in the Review
  /// Inbox: over the saved ticket with its PNR when there is one, as Save in
  /// its sheet does. [undoSave] takes it back.
  Future<({String tripId, Trip? before})> saveAsRead(TicketDraft draft) => _db.transaction(() async {
    final (from, to, date) = (draft.from, draft.to, draft.date);
    if (from == null || to == null || date == null) throw const TravelException(TravelFailure.missingPlace);
    final saved = await savedFor(draft);
    final tripId = await save(
      draft.id,
      TripInput(
        kind: saved?.kind ?? draft.kind,
        planned: false,
        from: from,
        to: to,
        date: date,
        departMinute: draft.departMinute,
        arriveMinute: saved?.arriveMinute,
        number: draft.number ?? saved?.number,
        operator: draft.operator ?? saved?.operator,
        travelClass: draft.travelClass ?? saved?.travelClass,
        coach: draft.coach ?? saved?.coach,
        seat: draft.seat ?? saved?.seat,
        berth: draft.berth ?? saved?.berth,
        reference: draft.reference,
        boardingPoint: saved?.boardingPoint,
        file: saved?.file,
      ),
      tripId: saved?.id,
    );
    return (tripId: tripId, before: saved);
  });

  /// Takes back [saveAsRead]: the ticket goes, or is as it was [before], and
  /// waiting ticket [id] is in the Review Inbox again.
  Future<void> undoSave(String id, {required String tripId, Trip? before}) => _db.transaction(() async {
    await _travel.delete(tripId);
    if (before != null) await _travel.restore(before);
    await _setStatus(id, 'pending', from: 'saved');
  });

  /// Takes waiting ticket [id] out of the Review Inbox; [restore] puts it
  /// back.
  Future<void> delete(String id) => _setStatus(id, 'deleted', from: 'pending');

  Future<void> restore(String id) => _setStatus(id, 'pending', from: 'deleted');

  Future<void> _setStatus(String id, String status, {required String from}) => _db.transaction(() async {
    final row = await _dao.getTicket(id);
    if (row == null || row.status != from) return;
    await _dao.updateTicket(id, TicketDraftsCompanion(status: Value(status), updatedAt: Value(_now)));
  });
}

enum _Kept { waiting, added }

/// [parsed] as its Review Inbox card shows it, before it is kept.
TicketDraft _draftOf(ParsedTicket parsed, {required DateTime receivedAt}) {
  final bus = parsed.kind != TicketSmsKind.train;
  final seat = parsed.seats.firstOrNull;
  return TicketDraft(
    id: '',
    kind: bus ? TripKind.bus : TripKind.train,
    reference: parsed.reference,
    receivedAt: receivedAt,
    senderCode: parsed.senderCode,
    date: parsed.date,
    departMinute: parsed.departMinute,
    number: bus ? parsed.route : parsed.trainNumber,
    operator: bus ? 'TNSTC' : null,
    from: parsed.from,
    to: parsed.to,
    travelClass: parsed.travelClass,
    coach: seat?.coach,
    seat: seat?.seat,
    berth: seat?.berth,
    seatStatus: seat?.status,
    extras: TicketInbox._extras(parsed),
  );
}

/// [row] as the Review Inbox shows it.
TicketDraft ticketDraftOf(TicketDraftRow row) {
  final bus = row.kind == 'bus';
  return TicketDraft(
    id: row.id,
    kind: bus ? TripKind.bus : TripKind.train,
    reference: row.reference,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(row.receivedAt),
    senderCode: row.senderCode,
    date: switch (row.travelDate) {
      final key? => dayFromKey(key),
      null => null,
    },
    departMinute: row.departMinute,
    number: bus ? row.busRoute : row.trainNumber,
    // Only TNSTC's messages are read so far (owner's messages, 30 Nov and
    // 9 Dec 2026).
    operator: bus ? 'TNSTC' : null,
    from: row.fromPlace,
    to: row.toPlace,
    travelClass: row.travelClass,
    coach: row.coach,
    seat: row.seat,
    berth: row.berth,
    seatStatus: row.seatStatus,
    extras: TicketExtras(
      chartPrepared: row.chartPrepared,
      boardingFrom: row.boardingFrom,
      vehicle: row.vehicle,
      conductorPhone: row.conductorPhone,
      platform: row.platform,
    ),
  );
}

/// Ticket SMS, shared by the SMS scan, the Review Inbox and the trip sheet.
@Riverpod(keepAlive: true)
TicketInbox ticketInbox(Ref ref) => TicketInbox(ref.watch(appDatabaseProvider), ref.watch(travelEngineProvider));
