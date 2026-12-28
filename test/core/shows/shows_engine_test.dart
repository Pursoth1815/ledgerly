import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/shows/show_types.dart';
import 'package:loopd/core/shows/shows_engine.dart';

import '../../support/show_email.dart';

/// Show tickets from BookMyShow's emails (Phase 12, part 3). Everything is
/// made up.
void main() {
  late AppDatabase db;
  late ShowsEngine shows;
  late DateTime now;
  final day = DateTime(2027, 1, 2);

  setUp(() {
    now = DateTime(2026, 12, 28, 10);
    db = AppDatabase(NativeDatabase.memory());
    shows = ShowsEngine(db, clock: () => now);
  });

  tearDown(() => db.close());

  Future<bool> ingest(String html) => shows.ingest(html, receivedAt: now);

  test('a booking waits, and is saved only when the owner says so', () async {
    expect(await ingest(showEmailOn(day)), isTrue);
    expect(await shows.watchSaved().first, isEmpty);
    final show = (await shows.pending()).single;
    expect((show.title, show.certificate, show.screen), ('Moonlit Harbour', 'UA13+', 'SCREEN 4'));
    expect(show.startsAt, DateTime(2027, 1, 2, 19, 30));
    expect(show.seats, ['F7', 'F8']);
    expect((show.tickets, show.totalPaise, show.qrText), (2, 44660, 'LOOPDEX'));

    expect(await shows.setStatus(show.id, ShowStatus.saved), ShowStatus.pending);
    expect(await shows.pending(), isEmpty);
    expect((await shows.watchSaved().first).single.id, show.id);
  });

  test('one booking is one ticket, even after it was deleted', () async {
    await ingest(showEmailOn(day));
    expect(await ingest(showEmailOn(day)), isFalse);
    final id = (await shows.pending()).single.id;
    await shows.setStatus(id, ShowStatus.deleted);
    expect(await ingest(showEmailOn(day)), isFalse);
    expect(await shows.pending(), isEmpty);
    expect(await ingest(showEmailOn(day, bookingId: 'LOOPDX2')), isTrue);
  });

  test('a show already over, or another email, is not kept', () async {
    expect(await ingest(showEmailOn(DateTime(2026, 12, 27))), isFalse);
    expect(await ingest('<p>This weekend at the movies!</p>'), isFalse);
    expect(await ingest(showEmailOn(DateTime(2026, 12, 28))), isTrue, reason: 'today still counts');
  });

  test('a show is upcoming until its day is over', () async {
    await ingest(showEmailOn(day));
    final show = (await shows.pending()).single;
    expect(show.isUpcoming(DateTime(2027, 1, 2, 23, 59)), isTrue);
    expect(show.isUpcoming(DateTime(2027, 1, 3)), isFalse);
    expect(showsToday([show], DateTime(2027, 1, 1, 23)), isEmpty);
    expect(showsToday([show], DateTime(2027, 1, 2, 8)), [show]);
  });

  test('a District booking keeps its app, language and format, and asks for a poster once', () async {
    expect(await ingest(districtEmailOn(day)), isTrue);
    final show = (await shows.pending()).single;
    expect((show.app, show.language, show.format, show.qrText), (ShowApp.district, 'Tamil', '2D', null));
    expect(show.startsAt, DateTime(2027, 1, 2, 18, 5));
    expect((await shows.missingPictures()).single, (id: show.id, title: 'Paper Boats', url: null));

    await shows.setPictureUrl(show.id, null);
    expect(await shows.missingPictures(), isEmpty, reason: 'looked for, and there is none');
    await shows.setPictureUrl(show.id, 'https://cdn.district.in/movies-assets/made-up.jpg');
    expect((await shows.missingPictures()).single.url, isNotNull, reason: 'found, to be downloaded');
  });

  test('a picture is wanted until it is here, the show is over or it is deleted', () async {
    await ingest(showEmailOn(day));
    await ingest(showEmailOn(day, bookingId: 'LOOPDX2'));
    await ingest(showEmailOn(DateTime(2026, 12, 29), bookingId: 'LOOPDX3'));
    final ids = {for (final show in await shows.pending()) show.bookingId: show.id};
    expect((await shows.missingPictures()).map((missing) => missing.id), unorderedEquals(ids.values));

    await shows.setPicture(ids['LOOPDEX']!, 'p1');
    await shows.setStatus(ids['LOOPDX2']!, ShowStatus.deleted);
    now = DateTime(2026, 12, 30);
    expect(await shows.missingPictures(), isEmpty);
    expect(await shows.fileIds(), {'p1'});

    await shows.setStatus(ids['LOOPDEX']!, ShowStatus.deleted);
    expect(await shows.fileIds(), isEmpty, reason: 'its picture goes at the next start');
  });
}
