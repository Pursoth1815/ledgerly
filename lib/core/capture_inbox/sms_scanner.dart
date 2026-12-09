import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart';

import '../background/background_job.dart';
import '../database/app_database.dart';
import '../ledger/banks.dart';
import '../ledger/ledger_engine.dart';
import '../platform/platform_api.g.dart';
import '../settings/sms_capture_setting.dart';
import '../travel/travel_engine.dart';
import 'account_example.dart';
import 'capture_inbox_engine.dart';
import 'capture_types.dart';
import 'payment_notifier.dart';
import 'ticket_inbox.dart';

part 'sms_scanner.g.dart';

final _log = Logger('core.sms_scan');

/// What the first import found (mockup `SmsSetup.dc.html`, S4b).
class SmsImport {
  const SmsImport({required this.batch, required this.report});

  final String batch;
  final IngestReport report;
}

/// Reads the phone's SMS inbox into the capture inbox (ADR 0007). The
/// receiver only makes this sooner: each time Loopd runs it reads every
/// message newer than the last one read, because HiOS can freeze Loopd so
/// the receiver never fires. A message deleted before it is read is lost.
class SmsScanner {
  SmsScanner(this._api, this._inbox, this._settings, {this._tickets, DateTime Function()? clock, Random? random})
    : _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final SmsApi _api;
  final CaptureInboxEngine _inbox;

  /// Where ticket SMS go (Travel part 4); without it they are skipped.
  final TicketInbox? _tickets;
  final SmsCaptureSettingStore _settings;
  final DateTime Function() _clock;
  final Random _random;

  /// Messages read per round trip to Kotlin.
  static const pageSize = 200;

  Future<void> _queue = Future.value();

  /// Whether Loopd may read SMS. Only Android's personal build can.
  Future<SmsAccess> access() async {
    if (defaultTargetPlatform != TargetPlatform.android) return SmsAccess.unavailable;
    return _api.smsAccess();
  }

  Future<SmsAccess> requestAccess() async {
    if (defaultTargetPlatform != TargetPlatform.android) return SmsAccess.unavailable;
    return _api.requestSmsAccess();
  }

  Future<void> openAppInfo() => _api.openAppInfo();

  Future<bool> isEnabled() => _settings.isEnabled();

  /// Turns capture off; the messages already in the Review Inbox stay.
  Future<void> turnOff() => _settings.setEnabled(enabled: false);

  /// Turns capture back on without a new import: it carries on from where
  /// it stopped.
  Future<bool> turnOnAgain() async {
    if (await _settings.checkpoint() == null) return false;
    await _settings.setEnabled(enabled: true);
    return true;
  }

  /// How many business messages arrived since [since]: the size of an import.
  Future<int> countSince(DateTime since) => _api.countInbox(since.toUtc().millisecondsSinceEpoch);

  /// The first-run import (S3): reads everything since [since], or, with
  /// none, starts from now so only new messages are read. Capture is on
  /// from then on.
  Future<SmsImport> startImport({DateTime? since, void Function(int done, int total)? onProgress}) async {
    final batch = List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final start = since ?? _clock();
    await _settings.saveCheckpoint(SmsCheckpoint(start.toUtc().millisecondsSinceEpoch, 0));
    await _settings.setEnabled(enabled: true);
    final report = since == null ? const IngestReport() : await scan(batch: batch, onProgress: onProgress);
    return SmsImport(batch: batch, report: report);
  }

  /// Reads the messages newer than the checkpoint, a page at a time, and
  /// saves the checkpoint after each page, so a stopped scan carries on from
  /// there. Scans never overlap.
  Future<IngestReport> scan({String? batch, void Function(int done, int total)? onProgress, bool Function()? stop}) {
    final result = _queue.then((_) => _scan(batch, onProgress, stop));
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// How far back [findExample] looks.
  static const exampleWindow = Duration(days: 90);

  /// The newest SMS from the bank with [bankCode] whose account digits fit
  /// [digits], for Add bank account (mockup A13). It only reads: nothing is
  /// kept, and the scan's checkpoint stays where it was. [stop] ends it
  /// early, when the owner has typed something else.
  Future<AccountExample> findExample({required String bankCode, required String digits, bool Function()? stop}) async {
    if (!await _settings.isEnabled() || await access() != SmsAccess.granted) {
      return const AccountExample(ExampleStatus.notLooked);
    }
    var found = const AccountExample(ExampleStatus.none);
    var at = SmsCheckpoint(_clock().subtract(exampleWindow).toUtc().millisecondsSinceEpoch, 0);
    while (!(stop?.call() ?? false)) {
      final page = await _api.readInbox(at.receivedAt, at.rowId, pageSize);
      for (final sms in page) {
        final sender = senderCode(sms.address);
        if (sender == null || bankCodeOfSender(sender) != bankCode) continue;
        final receivedAt = DateTime.fromMillisecondsSinceEpoch(sms.receivedAt);
        final parsed = parseSms(address: sms.address, body: sms.body, receivedAt: receivedAt);
        final example = compareExample(parsed, digits, receivedAt: receivedAt);
        // Oldest first, so the last one that fits is the newest.
        if (example.status == ExampleStatus.matches || example.status == ExampleStatus.allFour) found = example;
      }
      if (page.length < pageSize) break;
      at = SmsCheckpoint(page.last.receivedAt, page.last.id);
    }
    return found;
  }

  Future<IngestReport> _scan(String? batch, void Function(int, int)? onProgress, bool Function()? stop) async {
    if (!await _settings.isEnabled()) return const IngestReport();
    if (await access() != SmsAccess.granted) return const IngestReport();
    var checkpoint = await _settings.checkpoint();
    if (checkpoint == null) return const IngestReport();
    final total = onProgress == null ? 0 : await _api.countInbox(checkpoint.receivedAt);
    var report = const IngestReport();
    while (true) {
      final page = await _api.readInbox(checkpoint!.receivedAt, checkpoint.rowId, pageSize);
      if (page.isEmpty) break;
      final messages = [
        for (final sms in page)
          IncomingSms(
            address: sms.address,
            body: sms.body,
            receivedAt: DateTime.fromMillisecondsSinceEpoch(sms.receivedAt),
          ),
      ];
      report += await _inbox.ingest(messages, batch: batch);
      // A ticket that cannot be read never holds up the payments.
      try {
        await _tickets?.ingest(messages);
      } on Object catch (error) {
        _log.warning('tickets_failed type=${error.runtimeType}');
      }
      final last = page.last;
      checkpoint = SmsCheckpoint(last.receivedAt, last.id);
      await _settings.saveCheckpoint(checkpoint);
      onProgress?.call(report.read, max(total, report.read));
      if (page.length < pageSize || (stop?.call() ?? false)) break;
    }
    if (report.read > 0) _log.info('scan_done read=${report.read} added=${report.added} matched=${report.matched}');
    return report;
  }
}

/// The background job the SMS receiver starts (ADR 0013): reads the new
/// messages into the Review Inbox, announces them, then stops.
class SmsScanJob implements BackgroundJob {
  SmsScanJob(this._scanner, this._notifier, {required this._isOnScreen, this._afterScan});

  final SmsScanner _scanner;
  final PaymentNotifier _notifier;

  /// Runs after the messages are read and before they are announced, such
  /// as keeping a card bill paid more as an adjustment (B5), so its
  /// notification (B6) comes with them.
  final Future<void> Function()? _afterScan;

  /// Whether the owner is looking at Loopd, where Today shows the card.
  final bool Function() _isOnScreen;

  @override
  String get kind => 'sms.scan';

  @override
  Future<JobResult> run(JobRun run) async {
    await _notifier.start();
    final report = await _scanner.scan(stop: () => run.stopRequested);
    final detail = 'read=${report.read} added=${report.added}';
    // Stopped for the app to take over: it carries on there, and announces.
    if (run.stopRequested) return JobResult(outcome: JobOutcome.stopped, detail: detail);
    try {
      await _afterScan?.call();
    } on Object catch (error) {
      // The payments are in the inbox either way.
      _log.warning('after_scan_failed type=${error.runtimeType}');
    }
    var announced = 0;
    try {
      announced = await _notifier.announce(isOnScreen: _isOnScreen);
    } on PlatformException catch (error) {
      // The payments are in the inbox either way.
      _log.warning('announce_failed code=${error.code}');
    }
    return JobResult(outcome: JobOutcome.done, detail: '$detail announced=$announced');
  }
}

/// The scan job for an engine that has only the database (the headless
/// one).
SmsScanJob smsScanJob(
  AppDatabase database,
  PaymentNotifier notifier, {
  required bool Function() isOnScreen,
  Future<void> Function()? afterScan,
}) => SmsScanJob(
  SmsScanner(
    SmsApi(),
    CaptureInboxEngine(database, LedgerEngine(database)),
    SmsCaptureSettingStore(database),
    tickets: TicketInbox(database, TravelEngine(database)),
  ),
  notifier,
  isOnScreen: isOnScreen,
  afterScan: afterScan,
);

@Riverpod(keepAlive: true)
SmsScanner smsScanner(Ref ref) => SmsScanner(
  SmsApi(),
  ref.watch(captureInboxEngineProvider),
  SmsCaptureSettingStore(ref.watch(appDatabaseProvider)),
  tickets: ref.watch(ticketInboxProvider),
);
