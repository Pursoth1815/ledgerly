import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_mailboxes.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/bank_mailbox_setting.dart';
import 'package:loopd/core/settings/settings_dao.dart';
import 'package:loopd/core/shows/shows_engine.dart';

import '../../support/fake_mail_api.dart';
import '../../support/show_email.dart';

/// Bank emails fetched from Gmail (Phase 6, part 6, ADR 0019). Every
/// address, digit, card and shop is made up.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late BankMailboxStore store;
  late FakeMailApi api;
  late BankMailboxes mailboxes;
  late DateTime now;
  const address = 'asha.k@example.com';
  const code = 'abcdefghijklmnop';
  final at = DateTime(2026, 12, 9, 10, 4);

  const yesEmail = '''
Dear Customer,
Greetings from YES BANK.

INR 185.00 has been spent on your YES BANK Credit Card ending with 4417 at UPI_LAKE MESS on 09-12-2026 at 10:02:45 am. Avl Bal INR 1,23,456.00.

This is a system generated message. Please do not reply to this mail.
YES BANK''';

  const yesSms =
      'INR 185.00 spent on YES BANK Card X4417 @UPI_LAKE MESS 09-12-2026 10:02:45 am. '
      'Avl Lmt INR 1,23,456.00. SMS BLKCC 4417 to 9876500000 if not you';

  Future<List<CaptureDraft>> drafts() => db.select(db.captureDrafts).get();

  setUp(() async {
    now = at;
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db, clock: () => now);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      alertEmail: address,
    );
    inbox = CaptureInboxEngine(db, ledger, clock: () => now);
    store = BankMailboxStore(db);
    api = FakeMailApi();
    mailboxes = BankMailboxes(api, store, inbox, ledger, ShowsEngine(db, clock: () => now), clock: () => now);
  });

  tearDown(() => db.close());

  group('BankMailboxStore', () {
    test('keeps a mailbox as JSON and reads it back', () async {
      final mailbox = BankMailbox(
        address: address,
        uidValidity: 7,
        lastUid: 41,
        connectedAt: at,
        checkedAt: at.add(const Duration(minutes: 3)),
        trouble: MailboxTrouble.offline,
        lastFound: 2,
      );
      await store.save(mailbox);
      final back = (await store.find(address))!;
      expect(back.uidValidity, 7);
      expect(back.lastUid, 41);
      expect(back.connectedAt, at);
      expect(back.checkedAt, at.add(const Duration(minutes: 3)));
      expect(back.trouble, MailboxTrouble.offline);
      expect(back.lastFound, 2);
      expect((await store.all()).single.address, address);
    });

    test('never keeps the app password', () async {
      await mailboxes.connect(address, code);
      final rows = await db.select(db.appSettings).get();
      expect(rows.map((row) => row.value).join(), isNot(contains(code)));
    });

    test('skips a setting it cannot read', () async {
      final dao = SettingsDao(db);
      await dao.write('mail.box.x@example.com', '{oops');
      await dao.write('mail.box.y@example.com', jsonEncode({'v': 'no'}));
      expect(await store.all(), isEmpty);
    });

    test('copyWith clears the trouble unless it is passed', () {
      final mailbox = BankMailbox(
        address: address,
        uidValidity: 7,
        lastUid: 1,
        connectedAt: at,
        trouble: MailboxTrouble.failed,
      );
      expect(mailbox.copyWith(lastUid: 2).trouble, isNull);
      expect(mailbox.copyWith(trouble: MailboxTrouble.password).trouble, MailboxTrouble.password);
    });
  });

  group('connect', () {
    test('starts after the newest email, so older ones are never read', () async {
      api.receive(40, yesEmail, at.subtract(const Duration(days: 1)));
      expect(await mailboxes.connect(address, code), ConnectOutcome.connected);
      final mailbox = (await store.find(address))!;
      expect(mailbox.lastUid, 40);
      expect(mailbox.uidValidity, 7);
      expect(mailbox.connectedAt, at);

      final report = await mailboxes.checkAll();
      expect(report.added, 0);
      expect(await drafts(), isEmpty);
    });

    test('says why Gmail refused, and saves nothing', () async {
      expect(await mailboxes.connect(address, 'wrongwrongwrongw'), ConnectOutcome.wrongPassword);
      api.problem = MailProblem.notAllowed;
      expect(await mailboxes.connect(address, code), ConnectOutcome.notAllowed);
      api.problem = MailProblem.offline;
      expect(await mailboxes.connect(address, code), ConnectOutcome.offline);
      api.problem = MailProblem.failed;
      expect(await mailboxes.connect(address, code), ConnectOutcome.failed);
      expect(await store.all(), isEmpty);
    });

    test('disconnect forgets the password and the mailbox, and keeps the cards', () async {
      await mailboxes.connect(address, code);
      api.receive(1, yesEmail, at);
      await mailboxes.checkAll();
      await mailboxes.disconnect(address);
      expect(api.kept, isEmpty);
      expect(await store.all(), isEmpty);
      expect(await drafts(), hasLength(1));
    });
  });

  group('check', () {
    test('a new bank email becomes one card to confirm', () async {
      await mailboxes.connect(address, code);
      api.receive(1, yesEmail, at.add(const Duration(minutes: 1)));
      now = at.add(const Duration(minutes: 2));

      final report = await mailboxes.checkAll();
      expect(report.added, 1);
      final draft = (await drafts()).single;
      expect(draft.source, 'email');

      final mailbox = (await store.find(address))!;
      expect(mailbox.lastUid, 1);
      expect(mailbox.checkedAt, now);
      expect(mailbox.lastFound, 1);
      expect(mailbox.trouble, isNull);

      // The next check starts after it.
      expect((await mailboxes.checkAll()).added, 0);
      expect(api.fetches.last, (address, 7, 1));
    });

    test('an SMS and its email make one card', () async {
      await mailboxes.connect(address, code);
      await inbox.ingest([IncomingSms(address: 'AX-YESBNK-S', body: yesSms, receivedAt: at)]);
      api.receive(1, yesEmail, at.add(const Duration(minutes: 1)));
      await mailboxes.checkAll();
      final pending = (await drafts()).where((draft) => draft.status == 'pending').toList();
      expect(pending, hasLength(1));
    });

    test('keeps why a check failed, and where it was', () async {
      await mailboxes.connect(address, code);
      for (final (problem, trouble) in [
        (MailProblem.wrongPassword, MailboxTrouble.password),
        (MailProblem.notAllowed, MailboxTrouble.password),
        (MailProblem.offline, MailboxTrouble.offline),
        (MailProblem.failed, MailboxTrouble.failed),
        (MailProblem.unavailable, MailboxTrouble.failed),
      ]) {
        api.problem = problem;
        await mailboxes.checkAll();
        final mailbox = (await store.find(address))!;
        expect(mailbox.trouble, trouble, reason: problem.name);
        expect(mailbox.lastUid, 0);
      }
      api.problem = MailProblem.none;
      await mailboxes.checkAll();
      expect((await store.find(address))!.trouble, isNull);
    });

    test('a password lost in a restore needs a new one', () async {
      await mailboxes.connect(address, code);
      api.kept.clear();
      await mailboxes.checkAll();
      expect((await store.find(address))!.trouble, MailboxTrouble.password);
      final view = (await mailboxes.views()).single;
      expect(view.connected, isTrue);
      expect(view.needsPassword, isTrue);
    });

    test('a new UIDVALIDITY starts again after the newest email', () async {
      await mailboxes.connect(address, code);
      api
        ..uidValidity = 9
        ..receive(5, yesEmail, at);
      expect((await mailboxes.checkAll()).added, 0);
      final mailbox = (await store.find(address))!;
      expect(mailbox.uidValidity, 9);
      expect(mailbox.lastUid, 5);
    });

    test('skips a mailbox no account or card uses any more', () async {
      await mailboxes.connect(address, code);
      final kiwi = (await ledger.accounts(AccountKind.creditCard)).single;
      await ledger.saveAccountDetails(
        kiwi.id,
        nickname: kiwi.nickname,
        isDefault: kiwi.isDefault,
        billDueDay: kiwi.billDueDay,
        alertEmail: (address: null),
      );
      api.receive(1, yesEmail, at);
      await mailboxes.checkAll();
      expect(api.fetches, isEmpty);
    });

    test('on open, not again within half a minute', () async {
      await mailboxes.connect(address, code);
      await mailboxes.checkOnOpen();
      now = now.add(const Duration(seconds: 20));
      await mailboxes.checkOnOpen();
      expect(api.fetches, hasLength(1));
      now = now.add(const Duration(seconds: 15));
      await mailboxes.checkOnOpen();
      expect(api.fetches, hasLength(2));
      // Check now always runs.
      await mailboxes.checkAll();
      expect(api.fetches, hasLength(3));
    });
  });

  group('BookMyShow', () {
    const url = 'https://in.bmscdn.com/events/moviecard/made-up.jpg';
    late ShowsEngine shows;
    setUp(() async {
      shows = ShowsEngine(db, clock: () => now);
      await mailboxes.connect(address, code);
      api.receive(1, showEmailOn(DateTime(now.year, now.month, now.day + 5)), now, isShow: true);
    });

    /// Until the pictures after the last check are done.
    Future<void> settled() async {
      await mailboxes.checkAll();
      await pumpEventQueue();
    }

    test('a booking email becomes a show ticket, never a payment', () async {
      final report = await mailboxes.checkAll();
      expect((report.shows, report.added), (1, 0));
      final view = await inbox.view();
      expect(view.shows.single.title, 'Moonlit Harbour');
      expect(view.items, isEmpty);
      expect(view.count, 1);
      expect((await store.all()).single.lastUid, 1);
    });

    test('its picture is downloaded once, and tried again after being offline', () async {
      await settled();
      expect(api.pictures, [url]);
      expect((await shows.pending()).single.picture, isNull);

      api.picture = 'p1';
      await settled();
      expect(api.pictures, [url, url]);
      expect((await shows.pending()).single.picture?.id, 'p1');

      await settled();
      expect(api.pictures, hasLength(2), reason: 'it is here now');
    });
  });

  group('An email with no picture', () {
    const poster = 'https://cdn.district.in/movies-assets/images/cinema/paper.jpg';
    const page = '<img src="$poster" alt="Paper Boats">';
    late ShowsEngine shows;

    DateTime day() => DateTime(now.year, now.month, now.day + 5);

    Future<void> receiveEmail(String email) async {
      shows = ShowsEngine(db, clock: () => now);
      await mailboxes.connect(address, code);
      api.receive(1, email, now, isShow: true);
    }

    Future<void> receive(String movie) => receiveEmail(districtEmailOn(day(), movie: movie));

    Future<String?> check() async {
      await mailboxes.checkAll();
      await pumpEventQueue();
      return (await shows.pending()).single.picture?.id;
    }

    test("its poster comes from District's movies page, once it can be read", () async {
      await receive('Paper Boats (UA13+) | Tamil | 2D');
      expect(await check(), isNull);
      expect((api.moviePages, api.pictures.length), (1, 0), reason: 'offline');

      api
        ..movies = page
        ..picture = 'p1';
      expect(await check(), 'p1');
      expect(api.pictures, [poster]);
      await check();
      expect((api.moviePages, api.pictures.length), (2, 1), reason: 'it is here now');
    });

    test("a BookMyShow booking's poster is looked for the same way", () async {
      await receiveEmail(showEmailOn(day(), title: 'Paper Boats (UA13+)').replaceAll('moviecard', 'banner'));
      api
        ..movies = page
        ..picture = 'p1';
      expect(await check(), 'p1');
      expect((api.moviePages, api.pictures.single), (1, poster));
    });

    test('a movie the page does not list keeps no picture, and is not looked for again', () async {
      await receive('Another Tide (U) | Tamil | 2D');
      api
        ..movies = page
        ..picture = 'p1';
      expect(await check(), isNull);
      expect(await check(), isNull);
      expect((api.moviePages, api.pictures.length), (1, 0));
    });
  });

  test('views lists every alert email, connected or not', () async {
    await ledger.addAccount(
      kind: AccountKind.bank,
      name: 'Salary',
      bankCode: 'HDFCBK',
      last4: '5520',
      alertEmail: 'ravi.m@example.com',
    );
    await mailboxes.connect(address, code);
    final views = await mailboxes.views();
    expect(views.map((view) => view.address), containsAll([address, 'ravi.m@example.com']));
    final connected = views.firstWhere((view) => view.address == address);
    expect(connected.connected, isTrue);
    expect(connected.hasPassword, isTrue);
    expect(connected.users.single.nickname, 'Kiwi');
    expect(views.firstWhere((view) => view.address != address).connected, isFalse);
  });
}
