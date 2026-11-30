import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/background/background_job.dart';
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
