import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/logging/log_redaction.dart';
import 'package:loopd/core/logging/log_store.dart';
import 'package:loopd/core/logging/logging_setup.dart';
import 'package:path/path.dart' as p;

/// The log on this phone (ADR 0014). Everything is made up.
void main() {
  late Directory root;
  late DateTime now;
  late LogStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('loopd_logs');
    now = DateTime(2026, 12, 30, 14, 2, 11);
    store = LogStore(Directory(p.join(root.path, 'logs')), clock: () => now);
  });
  tearDown(() => root.deleteSync(recursive: true));

  List<String> files() => store.folder.listSync().map((file) => p.basename(file.path)).toList()..sort();

  test('one file a day, read back in order with Kotlin\'s lines', () {
    expect(store.read(), isEmpty, reason: 'nothing written yet');
    store.add(LogPart.sms, 'sms_scan scan_done read=3');
    now = DateTime(2026, 12, 31, 0, 0, 5);
    store.add(LogPart.app, 'two\nlines');
    File(p.join(store.folder.path, '2026-12-30-phone.log')).writeAsStringSync(
      '2026-12-30 09:00:01 REMIND posted kind=ticket\n2026-12-30 23:10:00 APP    crashed type=X\nhalf a li',
    );
    expect(files(), ['2026-12-30-app.log', '2026-12-30-phone.log', '2026-12-31-app.log']);
    expect(store.read(), [
      (day: '2026-12-30', time: '09:00:01', part: LogPart.reminders, text: 'posted kind=ticket'),
      (day: '2026-12-30', time: '14:02:11', part: LogPart.sms, text: 'sms_scan scan_done read=3'),
      (day: '2026-12-30', time: '23:10:00', part: LogPart.error, text: 'crashed type=X'),
      (day: '2026-12-31', time: '00:00:05', part: LogPart.app, text: 'two lines'),
    ]);
  });

  test('a line from Kotlin passes the same safety net', () {
    store.folder.createSync();
    File(p.join(store.folder.path, '2026-12-30-phone.log'))
        .writeAsStringSync('2026-12-30 09:00:01 SMS    paid Rs 62.00 to shop@okaxis from X2210\n');
    expect(store.read().single.text, 'paid [amount] to [id] from X[digits]');
  });

  test('what went wrong is an error, whichever part it was in', () {
    for (final (text, part) in [
      ('ended reason=crash status=0 importance=100', LogPart.error),
      ('ended reason=froze status=0 importance=400', LogPart.error),
      ('ended reason=low_memory status=0 importance=400', LogPart.sms),
      ('errors uncaught | StateError | package:loopd/app/app.dart:1:2', LogPart.error),
      ('backup weekly_failed code=folder_lost', LogPart.error),
      ('job_end kind=sms.scan engine=headless outcome=failed', LogPart.error),
      ('failed code=no_internet starts=1', LogPart.error),
      ('job_end kind=sms.scan engine=headless outcome=done failed=0', LogPart.sms),
    ]) {
      store.add(LogPart.sms, text);
      expect(store.read().last.part, part, reason: text);
      store.folder.deleteSync(recursive: true);
    }
  });

  test('30 days are kept, and Today, 7 and 30 days count today', () {
    for (final day in ['2026-11-30', '2026-12-01', '2026-12-23', '2026-12-24']) {
      now = DateTime.parse('$day 12:00:00');
      store.add(LogPart.app, 'opened');
    }
    now = DateTime(2026, 12, 30, 8);
    expect(store.read().map((line) => line.day), ['2026-12-01', '2026-12-23', '2026-12-24']);
    expect(store.isWithin('2026-12-24', 7), isTrue);
    expect(store.isWithin('2026-12-23', 7), isFalse);
    expect(store.isWithin('2026-12-29', 1), isFalse);
    store.tidy();
    expect(files(), ['2026-12-01-app.log', '2026-12-23-app.log', '2026-12-24-app.log']);
  });

  test('a day stops growing at its limit', () {
    store.add(LogPart.app, 'x' * (512 * 1024));
    final size = store.folder.listSync().whereType<File>().single.lengthSync();
    store.add(LogPart.app, 'one more');
    expect(store.folder.listSync().whereType<File>().single.lengthSync(), size);
  });

  test('a folder that can\'t be written never stops the app', () {
    File(p.join(root.path, 'logs')).writeAsStringSync('in the way');
    expect(() => store.add(LogPart.app, 'opened'), returnsNormally);
  });

  test('an error is its type and its place in Loopd, never its message', () {
    final record = LogRecord(
      Level.SEVERE,
      'uncaught',
      'app.errors',
      const FormatException('row 4417 amount Rs 900 for Asha'),
      StackTrace.fromString(
        '#0 int.parse (dart:core)\n#1 readRow (package:loopd/core/rows.dart:12:3)\n#2 main (package:loopd/main.dart:4:1)',
      ),
    );
    expect(formatStoredRecord(record), 'errors uncaught | FormatException | package:loopd/core/rows.dart:12:3');
  });

  test('an error keeps its code, and a long file its line', () {
    String stored(Object error) =>
        formatStoredRecord(LogRecord(Level.WARNING, 'save_failed', 'core.database', error, StackTrace.empty));
    expect(
      stored(const LedgerException(LedgerFailure.duplicateAccount)),
      'database save_failed | LedgerException(ledger.duplicate_account)',
    );
    expect(
      stored(PlatformException(code: 'file.unreadable', message: 'Asha 4417')),
      'database save_failed | PlatformException(file.unreadable)',
    );
    expect(
      redactSensitive('at package:loopd/core/ledger/ledger_engine.dart:1149:7'),
      endsWith('ledger_engine.dart:1149:7'),
    );
    expect(redactSensitive('ref 11494417'), 'ref [digits]');
  });

  group('what fails is logged once, with its place', () {
    late List<LogRecord> records;
    setUp(() {
      records = [];
      final listening = Logger.root.onRecord.listen(records.add);
      addTearDown(listening.cancel);
    });

    test('a save that is refused', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await expectLater(
        database.transaction(() async => throw const LedgerException(LedgerFailure.notFound)),
        throwsA(isA<LedgerException>()),
      );
      expect(
        formatStoredRecord(records.single),
        startsWith('database save_failed | LedgerException(ledger.not_found)'),
      );
    });

    test('a screen\'s data that cannot load', () {
      final broken = Provider<int>((ref) => throw StateError('Asha 4417'), name: 'broken');
      final above = Provider<int>((ref) => ref.watch(broken), name: 'above');
      final container = ProviderContainer(observers: const [LogObserver()], retry: (_, _) => null);
      addTearDown(container.dispose);
      expect(() => container.read(above), throwsA(anything));
      expect(records.map((record) => record.message), ['provider_failed name=broken']);
      expect(formatStoredRecord(records.single), startsWith('errors provider_failed name=broken | StateError'));
    });
  });
}
