// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Travel (proposal section 7), owned by `core/travel`. Dates are the local
// day as yyyy-mm-dd and times are minutes after local midnight: a trip leaves
// at the time printed on the ticket, whatever the phone's clock says.

/// One train or bus trip: a ticket, or a planned trip with no ticket yet.
@DataClassName('TripRow')
class Trips extends Table {
  TextColumn get id => text()();

  /// train or bus.
  TextColumn get kind => text().check(kind.isIn(const ['train', 'bus']))();

  /// True for a planned trip with no ticket yet (mockup T2).
  BoolColumn get planned => boolean()();

  /// A station code or a bus stand, as typed.
  TextColumn get fromPlace => text()();
  TextColumn get toPlace => text()();

  /// The day it leaves, yyyy-mm-dd.
  TextColumn get travelDate => text()();

  /// When it leaves, in minutes after midnight. A ticket always has one; a
  /// planned trip never does.
  IntColumn get departMinute => integer().nullable().check(departMinute.isBetweenValues(0, 1439))();

  /// When it arrives, in minutes after midnight; optional, as the railway
  /// SMS does not carry it (mockup 6b, "+ Arrival time"). It can be the next
  /// day.
  IntColumn get arriveMinute => integer().nullable().check(arriveMinute.isBetweenValues(0, 1439))();

  /// The train number, or the bus route.
  TextColumn get number => text().nullable()();

  /// The bus operator, such as TNSTC.
  TextColumn get operator => text().nullable()();

  /// The train's class, such as SL or 3A.
  TextColumn get travelClass => text().nullable()();
  TextColumn get coach => text().nullable()();

  /// The seat number: a bus seat, or a train's seat (chair car).
  TextColumn get seat => text().nullable()();

  /// A train's berth (owner, 7 Dec 2026: Berth and Seat no. apart).
  TextColumn get berth => text().nullable()();

  /// The PNR, or the bus ticket reference.
  TextColumn get reference => text().nullable()();

  /// A planned trip's book-by day, yyyy-mm-dd.
  TextColumn get bookBy => text().nullable()();

  /// A planned train's booking: general or tatkal.
  TextColumn get quota => text().nullable().check(quota.isIn(const ['general', 'tatkal']))();

  /// A Tatkal booking's class: ac or non_ac, as Tatkal opens at different
  /// times for each.
  TextColumn get tatkalClass => text().nullable().check(tatkalClass.isIn(const ['ac', 'non_ac']))();

  /// When the book-by reminder comes, in minutes after midnight.
  IntColumn get remindMinute => integer().nullable().check(remindMinute.isBetweenValues(0, 1439))();

  /// What the railway's SMS adds to a train ticket: whether the chart is
  /// prepared, and the station boarding is allowed from (Travel part 4).
  BoolColumn get chartPrepared => boolean().nullable()();
  TextColumn get boardingFrom => text().nullable()();

  /// What the bus's journey-day SMS adds: its number plate, the
  /// conductor's phone and the platform (Travel part 4).
  TextColumn get vehicle => text().nullable()();
  TextColumn get conductorPhone => text().nullable()();
  TextColumn get platform => text().nullable()();

  /// The ticket PDF or photo, kept encrypted on the phone (ADR 0010, mockup
  /// T1): its file id, pdf or image, its pages, and the crypto format it was
  /// written in. All four, or none.
  TextColumn get fileId => text().nullable()();
  TextColumn get fileKind => text().nullable().check(fileKind.isIn(const ['pdf', 'image']))();
  IntColumn get filePages => integer().nullable().check(filePages.isBiggerOrEqualValue(1))();
  IntColumn get cryptoFormat => integer().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
