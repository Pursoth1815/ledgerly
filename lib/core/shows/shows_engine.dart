import 'dart:math';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart';

import '../database/app_database.dart';
import '../travel/travel_types.dart';
import 'show_types.dart';
import 'shows_dao.dart';

part 'shows_engine.g.dart';

/// Show tickets from BookMyShow's and District's emails (Phase 12, part 3, ADR 0023). Each
/// one waits in the Review Inbox until the owner saves it. It never touches
/// money: the spend comes from the bank's own message.
class ShowsEngine {
  ShowsEngine(AppDatabase db, {DateTime Function()? clock, Random? random})
    : _dao = ShowsDao(db),
      _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final ShowsDao _dao;
  final DateTime Function() _clock;
  final Random _random;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  String _newId() => List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Reads a booking email's [html] and keeps its ticket for the Review
  /// Inbox. False when it is not a booking, its day is over, or the booking
  /// is known already, even deleted.
  Future<bool> ingest(String html, {required DateTime receivedAt}) async {
    final show = parseShowEmail(html);
    if (show == null) return false;
    final now = _clock();
    if (show.day.isBefore(DateTime(now.year, now.month, now.day))) return false;
    return _dao.insert(
      ShowsCompanion.insert(
        id: _newId(),
        app: show.app.name,
        bookingId: show.bookingId,
        title: show.title,
        certificate: Value(show.certificate),
        language: Value(show.language),
        format: Value(show.format),
        venue: show.venue,
        screen: Value(show.screen),
        city: Value(show.city),
        showDate: dayKey(show.day),
        startMinute: show.startMinute,
        seatClass: Value(show.seatClass),
        seats: show.seats.join(','),
        tickets: Value(show.tickets),
        qrText: Value(show.qrText),
        totalPaise: Value(show.totalPaise),
        pictureUrl: Value(show.pictureUrl),
        ticketUrl: Value(show.ticketUrl),
        status: ShowStatus.pending.name,
        receivedAt: receivedAt.toUtc().millisecondsSinceEpoch,
        createdAt: _now,
        updatedAt: _now,
      ),
    );
  }

  /// The shows waiting in the Review Inbox, newest email first.
  Future<List<ShowTicket>> pending() async => [for (final row in await _dao.pending()) _show(row)];

  /// Every saved show now.
  Future<List<ShowTicket>> saved() async => [
    for (final row in await _dao.kept())
      if (row.status == ShowStatus.saved.name) _show(row),
  ];

  /// Every saved show, as it changes.
  Stream<List<ShowTicket>> watchSaved() => _dao.watchSaved().map((rows) => [for (final row in rows) _show(row)]);

  /// Moves show [id] to [status] and returns where it was, for Undo. Null
  /// when there is no such show.
  Future<ShowStatus?> setStatus(String id, ShowStatus status) async {
    final row = await _dao.byId(id);
    if (row == null) return null;
    await _dao.change(id, ShowsCompanion(status: Value(status.name), updatedAt: Value(_now)));
    return ShowStatus.values.byName(row.status);
  }

  /// The pictures still to get, for shows not over. With no [url] the email
  /// had none, from either app: District's movies page may have one.
  Future<List<({String id, String title, String? url})>> missingPictures() async {
    final now = _clock();
    return [
      for (final row in await _dao.kept())
        if (row.pictureId == null && row.pictureUrl != '' && _show(row).isUpcoming(now))
          (id: row.id, title: row.title, url: row.pictureUrl),
    ];
  }

  /// Keeps the poster's address found for show [id], or that there is none.
  Future<void> setPictureUrl(String id, String? url) =>
      _dao.change(id, ShowsCompanion(pictureUrl: Value(url ?? ''), updatedAt: Value(_now)));

  /// Keeps the downloaded picture [fileId] with show [id].
  Future<void> setPicture(String id, String fileId) =>
      _dao.change(id, ShowsCompanion(pictureId: Value(fileId), updatedAt: Value(_now)));

  /// The ids of every picture the shows still use; the start sweep deletes
  /// any other file.
  Future<Set<String>> fileIds() async => {for (final row in await _dao.kept()) ?row.pictureId};

  static ShowTicket _show(ShowRow row) => ShowTicket(
    id: row.id,
    app: ShowApp.values.byName(row.app),
    bookingId: row.bookingId,
    title: row.title,
    certificate: row.certificate,
    language: row.language,
    format: row.format,
    venue: row.venue,
    screen: row.screen,
    city: row.city,
    day: dayFromKey(row.showDate),
    startMinute: row.startMinute,
    seatClass: row.seatClass,
    seats: [
      for (final seat in row.seats.split(','))
        if (seat.isNotEmpty) seat,
    ],
    tickets: row.tickets,
    qrText: row.qrText,
    totalPaise: row.totalPaise,
    pictureId: row.pictureId,
    ticketUrl: row.ticketUrl,
  );
}

@Riverpod(keepAlive: true)
ShowsEngine showsEngine(Ref ref) => ShowsEngine(ref.watch(appDatabaseProvider));

/// Every saved show, as it changes.
@riverpod
Stream<List<ShowTicket>> savedShows(Ref ref) => ref.watch(showsEngineProvider).watchSaved();
