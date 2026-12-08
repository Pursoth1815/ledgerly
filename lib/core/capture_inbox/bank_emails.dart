import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../ledger/alert_email.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../platform/platform_api.g.dart';
import '../settings/bank_email_setting.dart';
import 'capture_inbox_engine.dart';
import 'capture_types.dart';

part 'bank_emails.g.dart';

/// Whether this build can read bank emails from the mail app's
/// notifications: Android's personal build only (Phase 6, ADR 0018). The
/// store build and iOS never can. `bootstrap()` overrides it from the build
/// flavour.
@Riverpod(keepAlive: true)
bool bankEmailsAvailable(Ref ref) => false;

/// How the last read of bank emails went.
enum MailReadStatus {
  /// Bank emails are off.
  off,

  /// This build never reads them.
  unavailable,

  /// Notification access is not on for Loopd.
  noAccess,

  /// The reader did not connect after Loopd opened (mockup E5). New bank
  /// emails wait in the mail app.
  paused,

  /// The tray was read.
  done,
}

class MailRead {
  const MailRead(this.status, [this.report = const IngestReport()]);

  final MailReadStatus status;
  final IngestReport report;
}

/// Reads bank emails from the mail notifications in the tray when Loopd
/// opens, and when one arrives while it is on screen (ADR 0018). Android
/// connects the reader when asked; Kotlin lets go of it when Loopd leaves the
/// screen, so SMS still arrive (ADR 0007). Reads never overlap.
class BankEmailReader {
  BankEmailReader(
    this._api,
    this._inbox,
    this._ledger,
    this._settings, {
    this.connectWait = const Duration(seconds: 12),
    this.pollEvery = const Duration(milliseconds: 500),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? Future<void>.delayed;

  final MailApi _api;
  final CaptureInboxEngine _inbox;
  final LedgerEngine _ledger;
  final BankEmailSettingStore _settings;

  /// How long Loopd waits for Android to connect the reader before it says
  /// bank emails are paused. It took about 10 s in the spike.
  final Duration connectWait;
  final Duration pollEvery;
  final Future<void> Function(Duration) _sleep;

  Future<MailRead> _queue = Future.value(const MailRead(MailReadStatus.off));

  Future<MailAccess> access() async {
    if (defaultTargetPlatform != TargetPlatform.android) return MailAccess.unavailable;
    return _api.mailAccess();
  }

  Future<void> openAccessSettings() => _api.openMailAccessSettings();

  Future<void> openAppInfo() => _api.openAppInfo();

  /// False when Gmail is not installed.
  Future<bool> openMailApp() => _api.openMailApp();

  Future<bool> isEnabled() => _settings.isEnabled();

  /// Turning it off lets go of the reader at once; what was read stays in
  /// the Review Inbox.
  Future<void> setEnabled({required bool enabled}) async {
    await _settings.setEnabled(enabled: enabled);
    if (!enabled && defaultTargetPlatform == TargetPlatform.android) await _api.releaseReader();
  }

  /// Every alert email saved on a bank account or card.
  Future<Set<String>> savedAddresses() async =>
      alertEmailUses([...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)])
          .keys
          .toSet();

  /// Connects the reader if it is not, then adds the bank emails in the
  /// tray to the Review Inbox.
  Future<MailRead> read() {
    final result = _queue.then((_) => _read());
    _queue = result.catchError((Object _) => const MailRead(MailReadStatus.off));
    return result;
  }

  Future<MailRead> _read() async {
    if (!await isEnabled()) return const MailRead(MailReadStatus.off);
    switch (await access()) {
      case MailAccess.unavailable:
        return const MailRead(MailReadStatus.unavailable);
      case MailAccess.denied:
        return const MailRead(MailReadStatus.noAccess);
      case MailAccess.granted:
        break;
    }
    if (!await _connected()) return const MailRead(MailReadStatus.paused);
    final addresses = await savedAddresses();
    if (addresses.isEmpty) return const MailRead(MailReadStatus.done);
    final tray = await _api.readMailTray(addresses.toList());
    final report = await _inbox.ingestEmails([
      for (final notice in tray)
        IncomingEmail(
          address: notice.address,
          text: notice.text,
          postedAt: DateTime.fromMillisecondsSinceEpoch(notice.postedAt),
          sender: notice.sender,
        ),
    ]);
    return MailRead(MailReadStatus.done, report);
  }

  Future<bool> _connected() async {
    if (await _api.isReaderConnected()) return true;
    await _api.reconnectReader();
    var waited = Duration.zero;
    while (waited < connectWait) {
      await _sleep(pollEvery);
      waited += pollEvery;
      if (await _api.isReaderConnected()) return true;
    }
    return false;
  }
}

@Riverpod(keepAlive: true)
BankEmailReader bankEmailReader(Ref ref) => BankEmailReader(
  MailApi(),
  ref.watch(captureInboxEngineProvider),
  ref.watch(ledgerEngineProvider),
  BankEmailSettingStore(ref.watch(appDatabaseProvider)),
);

/// How the last read went, for More's Bank emails row and E5. Null before
/// the first read.
@Riverpod(keepAlive: true)
class BankEmailStatus extends _$BankEmailStatus {
  @override
  MailReadStatus? build() => null;

  void set(MailReadStatus status) => state = status;
}

/// Whether bank emails are on, for the switch in More. The first time, the
/// setup sheet turns them on (E1 to E3).
@Riverpod(keepAlive: true)
class BankEmailsOn extends _$BankEmailsOn {
  @override
  Future<bool> build() => ref.watch(bankEmailReaderProvider).isEnabled();

  /// Turns them back on without the setup. False when notification access
  /// is off, so the setup is needed.
  Future<bool> turnOnAgain() async {
    final reader = ref.read(bankEmailReaderProvider);
    if (await reader.access() != MailAccess.granted) return false;
    await reader.setEnabled(enabled: true);
    state = const AsyncData(true);
    return true;
  }

  Future<void> setOn() async {
    await ref.read(bankEmailReaderProvider).setEnabled(enabled: true);
    state = const AsyncData(true);
  }

  Future<void> turnOff() async {
    await ref.read(bankEmailReaderProvider).setEnabled(enabled: false);
    ref.read(bankEmailStatusProvider.notifier).set(MailReadStatus.off);
    state = const AsyncData(false);
  }
}
