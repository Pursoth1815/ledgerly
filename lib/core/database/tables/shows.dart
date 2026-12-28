// Drift's column CHECK constraints name the column inside its own getter,
// which this lint misreads as recursion.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Show tickets (Phase 12, part 3, ADR 0023), owned by `core/shows`.

/// One BookMyShow or District booking read from its email: waiting in the Review Inbox,
/// saved, or deleted. A deleted one stays, so its email read again does not
/// bring it back. The email itself is never kept.
@DataClassName('ShowRow')
class Shows extends Table {
  TextColumn get id => text()();

  /// Where it was booked; it sets the ticket's colours and Open app.
  TextColumn get app => text().check(app.isIn(const ['bookMyShow', 'district']))();

  /// One booking is one ticket, however many emails tell of it.
  TextColumn get bookingId => text().unique()();
  TextColumn get title => text()();
  TextColumn get certificate => text().nullable()();
  TextColumn get language => text().nullable()();
  TextColumn get format => text().nullable()();
  TextColumn get venue => text()();
  TextColumn get screen => text().nullable()();
  TextColumn get city => text().nullable()();

  /// The show's day, yyyy-mm-dd, and its start in minutes after midnight, by
  /// the venue's clock.
  TextColumn get showDate => text()();
  IntColumn get startMinute => integer().check(startMinute.isBetweenValues(0, 1439))();
  TextColumn get seatClass => text().nullable()();

  /// The seats, split by commas.
  TextColumn get seats => text()();
  IntColumn get tickets => integer().nullable()();

  /// What the ticket's QR code says; null when the email doesn't tell.
  TextColumn get qrText => text().nullable()();

  /// Shown on the ticket only: the spend comes from the bank's message.
  IntColumn get totalPaise => integer().nullable()();

  /// Where the movie's picture is, and its file id once it is downloaded and
  /// kept encrypted (ADR 0010). An empty address means it was looked for and
  /// not found, so it is not looked for again.
  TextColumn get pictureUrl => text().nullable()();
  TextColumn get pictureId => text().nullable()();

  /// The booking's own page on BookMyShow, which its app opens on the ticket.
  /// It is private, so it is never logged or shown.
  TextColumn get ticketUrl => text().nullable()();

  TextColumn get status => text().check(status.isIn(const ['pending', 'saved', 'deleted']))();

  /// UTC milliseconds.
  IntColumn get receivedAt => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
