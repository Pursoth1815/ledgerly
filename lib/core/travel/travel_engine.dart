import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'travel_dao.dart';
import 'travel_types.dart';

part 'travel_engine.g.dart';

/// Saves, changes and lists trips (proposal section 7). The only writer of
/// the trips table.
///
/// A planned trip keeps its book-by day, booking and reminder time; a ticket
/// keeps its departure time. Adding the ticket to a planned trip turns the
/// same trip into a ticket, so it keeps its place.
class TravelEngine {
  TravelEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = TravelDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final TravelDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Every trip, as it changes.
  Stream<List<Trip>> watchTrips() => _dao.watchAll().map((rows) => [for (final row in rows) _trip(row)]);

  /// Every trip, now.
  Future<List<Trip>> trips() async => [for (final row in await _dao.all()) _trip(row)];

  /// One trip, as it changes; null once it is deleted.
  Stream<Trip?> watchTrip(String id) => _dao.watchById(id).map((row) => row == null ? null : _trip(row));

  Future<Trip?> trip(String id) async {
    final row = await _dao.byId(id);
    return row == null ? null : _trip(row);
  }

  /// Saves a new trip and returns its id.
  Future<String> add(TripInput input) async {
    final id = _newId();
    final now = _now;
    await _dao.insert(_row(_checked(input), id: id, createdAt: now, updatedAt: now));
    return id;
  }

  /// Changes trip [id], or turns a planned trip into a ticket.
  Future<void> edit(String id, TripInput input) async {
    final checked = _checked(input);
    final existing = await _dao.byId(id);
    if (existing == null) throw const TravelException(TravelFailure.notFound);
    await _dao.change(id, _row(checked, id: id, createdAt: existing.createdAt, updatedAt: _now));
  }

  /// Deletes trip [id] and returns it, so Undo can put it back.
  Future<Trip> delete(String id) async {
    final row = await _dao.byId(id);
    if (row == null) throw const TravelException(TravelFailure.notFound);
    await _dao.remove(id);
    return _trip(row);
  }

  /// Sets or clears a ticket's arrival time, in minutes after midnight. A
  /// planned trip has none: saving it again drops it.
  Future<void> setArrival(String id, int? minute) async {
    final existing = await trip(id);
    if (existing == null) throw const TravelException(TravelFailure.notFound);
    await _dao.setArrival(id, minute, updatedAt: _now);
  }

  /// Attaches [file] to ticket [id], or takes it off with null. A planned
  /// trip has none. The file a ticket had stays on the phone until the next
  /// start.
  Future<void> setFile(String id, TicketFile? file) async {
    final existing = await trip(id);
    if (existing == null) throw const TravelException(TravelFailure.notFound);
    if (existing.planned && file != null) return;
    await _dao.setFile(
      id,
      fileId: file?.id,
      kind: file?.kind.db,
      pages: file?.pages,
      format: file?.format,
      updatedAt: _now,
    );
  }

  /// The saved ticket whose PNR or ticket reference is [reference], the
  /// newest when there are more; null when none is. A planned trip has none.
  Future<Trip?> ticketWithReference(String reference) async {
    final rows = await _dao.ticketsWithReference(reference);
    if (rows.isEmpty) return null;
    rows.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return _trip(rows.first);
  }

  /// Adds what a ticket SMS says to ticket [id]: each part it says replaces
  /// the one kept, and the rest stays. [route] is a bus's route number, kept
  /// only when the ticket has none.
  Future<void> addExtras(String id, TicketExtras extras, {String? route}) async {
    final existing = await trip(id);
    if (existing == null) throw const TravelException(TravelFailure.notFound);
    if (existing.planned) return;
    final kept = existing.extras.updatedBy(extras);
    await _dao.setExtras(
      id,
      _extrasRow(kept).copyWith(
        number: existing.number == null && route != null ? Value(route) : const Value.absent(),
        updatedAt: Value(_now),
      ),
    );
  }

  static TripsCompanion _extrasRow(TicketExtras extras) => TripsCompanion(
    chartPrepared: Value(extras.chartPrepared),
    boardingFrom: Value(extras.boardingFrom),
    vehicle: Value(extras.vehicle),
    conductorPhone: Value(extras.conductorPhone),
    platform: Value(extras.platform),
  );

  /// The ids of every ticket file the trips still use. Any other stored file
  /// is left over, and the start sweep deletes it.
  Future<Set<String>> fileIds() async => {for (final row in await _dao.all()) ?row.fileId};

  /// Puts back a trip that [delete] removed.
  Future<void> restore(Trip trip) async {
    await _dao.insert(_row(trip, id: trip.id, createdAt: _now, updatedAt: _now));
    if (!trip.extras.isEmpty) await _dao.setExtras(trip.id, _extrasRow(trip.extras));
  }

  /// Tidies [input] and refuses what cannot be saved. Text is trimmed, and
  /// a train's station codes are capitals. A ticket drops the planned
  /// fields and a planned trip drops its time. Tatkal is booked the day
  /// before travel.
  TripInput _checked(TripInput input) {
    String? clean(String? text) => switch (text?.trim()) {
      final text? when text.isNotEmpty => text,
      _ => null,
    };
    String place(String text) => input.kind == TripKind.train ? text.trim().toUpperCase() : text.trim();
    final (from, to) = (place(input.from), place(input.to));
    // A trip to book can be planned before its places are known.
    if (!input.planned && (from.isEmpty || to.isEmpty)) throw const TravelException(TravelFailure.missingPlace);
    final date = DateTime(input.date.year, input.date.month, input.date.day);
    final train = input.kind == TripKind.train;
    if (!input.planned) {
      if (input.departMinute == null) throw const TravelException(TravelFailure.missingTime);
      return TripInput(
        kind: input.kind,
        planned: false,
        from: from,
        to: to,
        date: date,
        departMinute: input.departMinute,
        arriveMinute: input.arriveMinute,
        number: clean(input.number),
        operator: train ? null : clean(input.operator),
        // A bus's class of service, as printed, picks its seat plan.
        travelClass: train ? clean(input.travelClass)?.toUpperCase() : clean(input.travelClass),
        coach: train ? clean(input.coach)?.toUpperCase() : null,
        seat: clean(input.seat),
        berth: train ? clean(input.berth)?.toUpperCase() : null,
        reference: clean(input.reference),
        boardingPoint: train ? null : clean(input.boardingPoint),
        file: input.file,
      );
    }
    final quota = train ? input.quota ?? TripQuota.general : null;
    final tatkalClass = quota == TripQuota.tatkal ? input.tatkalClass ?? TatkalClass.ac : null;
    final bookBy = quota == TripQuota.tatkal ? tatkalBookBy(date) : input.bookBy ?? date;
    final bookByDay = DateTime(bookBy.year, bookBy.month, bookBy.day);
    if (bookByDay.isAfter(date)) throw const TravelException(TravelFailure.bookByAfterTravel);
    return TripInput(
      kind: input.kind,
      planned: true,
      from: from,
      to: to,
      date: date,
      bookBy: bookByDay,
      quota: quota,
      tatkalClass: tatkalClass,
      remindMinute: input.remindMinute ?? bookingRemindMinute(input.kind, quota: quota, tatkalClass: tatkalClass),
    );
  }

  static TripsCompanion _row(TripInput trip, {required String id, required int createdAt, required int updatedAt}) =>
      TripsCompanion.insert(
        id: id,
        kind: trip.kind.db,
        planned: trip.planned,
        fromPlace: trip.from,
        toPlace: trip.to,
        travelDate: dayKey(trip.date),
        departMinute: Value(trip.departMinute),
        arriveMinute: Value(trip.arriveMinute),
        number: Value(trip.number),
        operator: Value(trip.operator),
        travelClass: Value(trip.travelClass),
        coach: Value(trip.coach),
        seat: Value(trip.seat),
        berth: Value(trip.berth),
        reference: Value(trip.reference),
        // A bus's boarding point shares the column a train's SMS boarding
        // station uses; a train's is left to its SMS.
        boardingFrom: trip.kind == TripKind.bus ? Value(trip.boardingPoint) : const Value.absent(),
        bookBy: Value(switch (trip.bookBy) {
          final day? => dayKey(day),
          null => null,
        }),
        quota: Value(trip.quota?.db),
        tatkalClass: Value(trip.tatkalClass?.db),
        remindMinute: Value(trip.remindMinute),
        fileId: Value(trip.file?.id),
        fileKind: Value(trip.file?.kind.db),
        filePages: Value(trip.file?.pages),
        cryptoFormat: Value(trip.file?.format),
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  static Trip _trip(TripRow row) => Trip(
    id: row.id,
    kind: TripKind.fromDb(row.kind),
    planned: row.planned,
    from: row.fromPlace,
    to: row.toPlace,
    date: dayFromKey(row.travelDate),
    departMinute: row.departMinute,
    arriveMinute: row.arriveMinute,
    number: row.number,
    operator: row.operator,
    travelClass: row.travelClass,
    coach: row.coach,
    seat: row.seat,
    berth: row.berth,
    reference: row.reference,
    boardingPoint: row.kind == TripKind.bus.db ? row.boardingFrom : null,
    bookBy: switch (row.bookBy) {
      final key? => dayFromKey(key),
      null => null,
    },
    quota: TripQuota.fromDb(row.quota),
    tatkalClass: TatkalClass.fromDb(row.tatkalClass),
    remindMinute: row.remindMinute,
    file: switch ((row.fileId, row.fileKind)) {
      (final id?, final kind?) => TicketFile(
        id: id,
        kind: TicketFileKind.fromDb(kind),
        pages: row.filePages ?? 1,
        format: row.cryptoFormat ?? TicketFile.currentFormat,
      ),
      _ => null,
    },
    extras: TicketExtras(
      chartPrepared: row.chartPrepared,
      boardingFrom: row.boardingFrom,
      vehicle: row.vehicle,
      conductorPhone: row.conductorPhone,
      platform: row.platform,
    ),
  );
}

@Riverpod(keepAlive: true)
TravelEngine travelEngine(Ref ref) => TravelEngine(ref.watch(appDatabaseProvider));
