import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
import 'package:loopd/core/capture_inbox/account_example.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/payment_notifier.dart';
import 'package:loopd/core/capture_inbox/sms_scanner.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/settings/notice_setting.dart';
import 'package:loopd/core/settings/sms_capture_setting.dart';

import '../../support/fake_notice_api.dart';
import '../../support/fake_sms_api.dart';

/// Reading the SMS inbox from where it last stopped (ADR 0007).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late CaptureInboxEngine inbox;
  late FakeSmsApi api;
  late SmsScanner scanner;
  late SmsCaptureSettingStore settings;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final ledger = LedgerEngine(db);
    await ledger.ensureDefaults();
    await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
    await ledger.addAccount(kind: AccountKind.bank, name: 'Primary', bankCode: 'FEDBNK', last4: '2210');
    inbox = CaptureInboxEngine(db, ledger);
    api = FakeSmsApi(inbox: sampleInbox())..access = SmsAccess.granted;
    settings = SmsCaptureSettingStore(db);
    scanner = SmsScanner(api, inbox, settings, clock: () => DateTime(2026, 11, 15, 12));
  });
  tearDown(() => db.close());

  test('nothing is read until capture is set up', () async {
    expect((await scanner.scan()).read, 0);
  });

  test('the first import reads from the chosen day and turns capture on', () async {
    final progress = <(int, int)>[];
    final result = await scanner.startImport(
      since: DateTime(2026, 11),
      onProgress: (done, total) => progress.add((done, total)),
    );
    // Five November messages from banks; the OTP is read and skipped.
    expect(result.report.read, 5);
    expect(result.report.added, 4);
    expect(progress.last, (5, 5));
    expect(await settings.isEnabled(), isTrue);
    expect((await inbox.viewOfBatch(result.batch)).count, 4);
  });

  test('a scan carries on from where the last one stopped', () async {
    await scanner.startImport(since: DateTime(2026, 11));
    final again = await scanner.scan();
    expect(again.read, 0);
    api.inbox.add(
      InboxSms(
        id: 99,
        address: 'AX-YESBNK-S',
        body: 'INR 120.00 spent on YES BANK Card X4417 @UPI_TEA STALL 15-11-2026 11:00:00 am.',
        receivedAt: DateTime(2026, 11, 15, 11).millisecondsSinceEpoch,
      ),
    );
    final next = await scanner.scan();
    expect(next.read, 1);
    expect(next.added, 1);
  });

  test('only new messages: nothing from before is read', () async {
    final result = await scanner.startImport();
    expect(result.report.read, 0);
    expect(await scanner.scan(), isA<Object>());
    expect(await inbox.pending(), isEmpty);
  });

  test('turned off, it reads nothing; turned on again, it carries on', () async {
    await scanner.startImport(since: DateTime(2026, 11));
    await scanner.turnOff();
    api.inbox.add(
      InboxSms(
        id: 99,
        address: 'AX-YESBNK-S',
        body: 'INR 120.00 spent on YES BANK Card X4417 @UPI_TEA STALL 15-11-2026 11:00:00 am.',
        receivedAt: DateTime(2026, 11, 15, 11).millisecondsSinceEpoch,
      ),
    );
    expect((await scanner.scan()).read, 0);
    expect(await scanner.turnOnAgain(), isTrue);
    expect((await scanner.scan()).added, 1);
  });

  test('without SMS access nothing is read', () async {
    await scanner.startImport(since: DateTime(2026, 11));
    api.access = SmsAccess.denied;
    api.inbox.add(
      InboxSms(id: 99, address: 'AX-YESBNK-S', body: 'INR 1.00 spent on YES BANK Card X4417', receivedAt: 1 << 50),
    );
    expect((await scanner.scan()).read, 0);
  });

  group('an example for a new account (1 Dec 2026)', () {
    const credit = 'ICICI Bank Account XX864 credited:Rs. 520.00 on 01-Nov-26. Info INF*INFT*01.';
    var id = 200;
    void add(String body, {String from = 'VM-ICICIT-S', DateTime? at}) => api.inbox.add(
      InboxSms(
        id: ++id,
        address: from,
        body: body,
        receivedAt: (at ?? DateTime(2026, 11, 1, 10)).millisecondsSinceEpoch,
      ),
    );
    Future<AccountExample> find([String digits = '864']) => scanner.findExample(bankCode: 'ICICIT', digits: digits);

    setUp(() => settings.setEnabled(enabled: true));

    Future<String> everything() async {
      final kept = StringBuffer();
      for (final table in db.allTables) {
        final rows = await db.customSelect('SELECT * FROM "${table.actualTableName}"').get();
        kept.writeln('${table.actualTableName} ${[for (final row in rows) row.data]}');
      }
      return kept.toString();
    }

    test('finds one, and changes nothing at all', () async {
      await settings.saveCheckpoint(const SmsCheckpoint(12345, 6));
      add(credit);
      final before = await everything();
      final example = await find();
      expect((example.status, example.digits, example.shown), (ExampleStatus.matches, '864', 'Account XX864'));
      expect(example.receivedAt, DateTime(2026, 11, 1, 10));
      expect(await everything(), before);
    });

    test('uses the newest one that fits, over several pages', () async {
      add(credit);
      for (var i = 0; i < SmsScanner.pageSize * 2; i++) {
        add(
          'Rs 10.00 debited from A/c XX2210.',
          from: 'VM-FEDBNK-S',
          at: DateTime(2026, 11, 2).add(Duration(minutes: i)),
        );
      }
      add(credit.replaceFirst('XX864', 'XX4864'), from: 'AX-ICICIB-S', at: DateTime(2026, 11, 14));
      add(credit.replaceFirst('XX864', 'XX927'), at: DateTime(2026, 11, 15));
      final example = await find();
      expect((example.status, example.digits), (ExampleStatus.allFour, '4864'));
      expect(example.receivedAt, DateTime(2026, 11, 14));
    });

    test('never uses another bank, a card, an offer, or an SMS older than 90 days', () async {
      add(credit, from: 'VM-HDFCBK-S');
      add(credit, from: 'VM-ICICIT-P');
      add(credit, at: DateTime(2026, 8, 1));
      add('INR 10.00 spent using ICICI Bank Card XX864 on 07-Nov-26 on LAKE FOODS.');
      add('Payment of INR 10.00 has been received on your ICICI Bank Credit Card Account 4xxx864 on 13-NOV-26.');
      add('Rs 10.00 debited via Debit Card from A/c XX864 on 07-Nov-26.');
      add('482913 is your OTP for Account XX864 to pay Rs 10.00.');
      expect((await find()).status, ExampleStatus.none);
    });

    test('does not look when detection is off or not allowed', () async {
      add(credit);
      api.access = SmsAccess.denied;
      expect((await find()).status, ExampleStatus.notLooked);
      api.access = SmsAccess.granted;
      await settings.setEnabled(enabled: false);
      expect((await find()).status, ExampleStatus.notLooked);
    });

    test('a pasted one must name the bank and show three or four digits', () {
      AccountExample check(String text) =>
          checkPastedExample(text, '864', bankCode: 'ICICIT', now: DateTime(2026, 11, 15));
      expect(check('  $credit ').status, ExampleStatus.matches);
      expect(check(credit).receivedAt, isNull);
      expect(check(credit.replaceFirst('XX864', 'XX4864')).status, ExampleStatus.allFour);
      for (final digits in ['927', '3927']) {
        final example = check(credit.replaceFirst('XX864', 'XX$digits'));
        expect((example.status, example.digits), (ExampleStatus.different, digits));
      }
      for (final text in [
        '',
        'hello',
        credit.replaceFirst('ICICI Bank ', ''),
        credit.replaceFirst('ICICI', 'HDFC'),
        credit.replaceFirst('XX864', 'XX64'),
        credit.replaceFirst('XX864', ''),
        'INR 10.00 spent using ICICI Bank Card XX4864 on 07-Nov-26 on LAKE FOODS.',
        '$credit${'x' * CaptureInboxEngine.pasteMax}',
      ]) {
        expect(check(text).status, ExampleStatus.unreadable, reason: text.length > 99 ? 'too long' : text);
      }
    });
  });

  test('the background job reads the new messages', () async {
    await settings.saveCheckpoint(SmsCheckpoint(DateTime(2026, 11).millisecondsSinceEpoch, 0));
    await settings.setEnabled(enabled: true);
    final notices = FakeNoticeApi();
    final notifier = PaymentNotifier(notices, inbox, LedgerEngine(db), NoticeSettingStore(db));
    final result = await SmsScanJob(scanner, notifier, isOnScreen: () => false).run(JobRun(runId: 'r1', attempt: 0));
    expect(result.outcome, JobOutcome.done);
    expect(result.detail, 'read=5 added=4 announced=${notices.showing.length}');
    expect(notices.showing, isNotEmpty);
  });
}
