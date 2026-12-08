import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/capture_inbox/bank_emails.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/bank_email_setting.dart';

import '../../support/fake_mail_api.dart';

/// Reading bank emails from the mail notifications when Loopd opens
/// (Phase 6, ADR 0018). Made-up emails and addresses only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LedgerEngine ledger;
  late CaptureInboxEngine inbox;
  late FakeMailApi api;
  late BankEmailSettingStore settings;
  late BankEmailReader reader;
  late List<Duration> slept;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerEngine(db);
    await ledger.ensureDefaults();
    await ledger.addAccount(
      kind: AccountKind.creditCard,
      name: 'Kiwi',
      bankCode: 'YESBNK',
      last4: '4417',
      alertEmail: 'asha.k@example.com',
    );
    inbox = CaptureInboxEngine(db, ledger);
    api = FakeMailApi(tray: [sampleMail()]);
    settings = BankEmailSettingStore(db);
    slept = [];
    reader = BankEmailReader(
      api,
      inbox,
      ledger,
      settings,
      connectWait: const Duration(seconds: 2),
      sleep: (duration) async => slept.add(duration),
    );
  });
  tearDown(() => db.close());

  test('nothing is read while bank emails are off', () async {
    final read = await reader.read();
    expect(read.status, MailReadStatus.off);
    expect(api.askedFor, isNull);
    expect(await inbox.pending(), isEmpty);
  });

  test('without notification access nothing is read', () async {
    await settings.setEnabled(enabled: true);
    api.access = MailAccess.denied;
    expect((await reader.read()).status, MailReadStatus.noAccess);
    expect(api.askedFor, isNull);
  });

  test('the tray is read for the saved alert emails only, into the Review Inbox', () async {
    await settings.setEnabled(enabled: true);
    api.tray.add(sampleMail(address: 'someone@example.com', key: 'k2'));
    final read = await reader.read();
    expect(read.status, MailReadStatus.done);
    expect(read.report.added, 1);
    expect(api.askedFor, ['asha.k@example.com']);
    expect((await inbox.pending()).single.isEmail, isTrue);
  });

  test('read again on the next open, the same email is kept once', () async {
    await settings.setEnabled(enabled: true);
    await reader.read();
    final again = await reader.read();
    expect(again.report.added, 0);
    expect(await inbox.pending(), hasLength(1));
  });

  test('a reader that let go is connected again before the tray is read', () async {
    await settings.setEnabled(enabled: true);
    api
      ..connected = false
      ..connectAfter = 2;
    final read = await reader.read();
    expect(api.reconnects, 1);
    expect(read.status, MailReadStatus.done);
    expect(read.report.added, 1);
  });

  test('a reader that does not connect in time is paused, and nothing is read', () async {
    await settings.setEnabled(enabled: true);
    api
      ..connected = false
      ..connectAfter = null;
    final read = await reader.read();
    expect(read.status, MailReadStatus.paused);
    expect(api.askedFor, isNull);
    expect(slept.fold(Duration.zero, (a, b) => a + b), const Duration(seconds: 2));
  });

  test('with no alert email saved, the tray is not read', () async {
    await settings.setEnabled(enabled: true);
    final card = (await ledger.accounts(AccountKind.creditCard)).single;
    await ledger.saveAccountDetails(
      card.id,
      nickname: card.nickname,
      isDefault: card.isDefault,
      billDueDay: card.billDueDay,
      alertEmail: (address: null),
    );
    final read = await reader.read();
    expect(read.status, MailReadStatus.done);
    expect(api.askedFor, isNull);
  });

  test('turning bank emails off lets go of the reader', () async {
    await reader.setEnabled(enabled: true);
    await reader.setEnabled(enabled: false);
    expect(api.releases, 1);
    expect(await settings.isEnabled(), isFalse);
  });
}
