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

  /// The train number, or the bus route.
  TextColumn get number => text().nullable()();

  /// The bus operator, such as TNSTC.
  TextColumn get operator => text().nullable()();

  /// The train's class, such as SL or 3A.
  TextColumn get travelClass => text().nullable()();
  TextColumn get coach => text().nullable()();

  /// The berth or the seat.
  TextColumn get seat => text().nullable()();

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

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
