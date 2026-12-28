import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sms_parser/sms_parser.dart' show findPoster, isShowPicture;

import '../database/app_database.dart';
import '../ledger/alert_email.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../platform/platform_api.g.dart';
import '../settings/bank_mailbox_setting.dart';
import '../shows/shows_engine.dart';
import 'bank_emails.dart';
import 'capture_inbox_engine.dart';
import 'capture_types.dart';

part 'bank_mailboxes.g.dart';

final _log = Logger('core.bank_mail');

/// How connecting a mailbox went (screens E8 and E9).
enum ConnectOutcome { connected, wrongPassword, notAllowed, offline, failed }

/// One alert email as the Bank emails sheet shows it (E7, E10, E11).
class MailboxView {
  const MailboxView({required this.address, required this.users, this.mailbox, this.hasPassword = false});

  final String address;

  /// The accounts and cards that use this address.
  final List<LedgerAccount> users;

  /// Null until it is connected.
  final BankMailbox? mailbox;

  /// Whether this phone keeps its app password.
  final bool hasPassword;

  bool get connected => mailbox != null;

  /// It needs a new app password: Gmail refused it, or none is kept here.
  bool get needsPassword => connected && (!hasPassword || mailbox!.trouble == MailboxTrouble.password);

  /// Connected, but not read since the start of [today].
  bool isUnreadOn(DateTime today) =>
      connected &&
      !needsPassword &&
      (mailbox!.checkedAt?.toLocal().isBefore(DateTime(today.year, today.month, today.day)) ?? true);
}

/// Bank alert emails fetched from the owner's Gmail (Phase 6, ADR 0019): each
/// alert email is a mailbox, connected once with a Gmail app password. When
/// Loopd starts, and when the owner asks (owner, 13 Dec 2026), every
/// connected mailbox is read from where the last check stopped, read-only, and each bank email
/// goes to the Review Inbox ([CaptureInboxEngine.ingestEmails]). Only
/// Android's personal build; the store build has no internet.
class BankMailboxes {
  BankMailboxes(this._api, this._store, this._inbox, this._ledger, this._shows, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final MailApi _api;
  final BankMailboxStore _store;
  final CaptureInboxEngine _inbox;
  final LedgerEngine _ledger;
  final ShowsEngine _shows;
  final DateTime Function() _clock;

  /// Checks run one at a time.
  Future<void> _queue = Future.value();

  /// When the last automatic check started.
  DateTime? _lastAuto;

  /// An automatic check is skipped this soon after the last, so switching
  /// apps back and forth doesn't sign in to Gmail each time.
  static const autoGap = Duration(seconds: 30);

  /// Every alert email saved on an account or card, first saved first, with
  /// its mailbox when connected.
  Future<List<MailboxView>> views() async {
    final accounts = [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)];
    final saved = {for (final mailbox in await _store.all()) mailbox.address: mailbox};
    return [
      for (final MapEntry(key: address, value: users) in alertEmailUses(accounts).entries)
        MailboxView(
          address: address,
          users: users,
          mailbox: saved[address],
          hasPassword: saved[address] != null && await _api.hasPassword(address),
        ),
    ];
  }

  /// Signs in once with [appPassword] to check it. Gmail accepting it keeps
  /// it on the phone and starts the mailbox after its newest email: only
  /// emails that arrive later are read (owner, 8 Dec 2026).
  Future<ConnectOutcome> connect(String address, String appPassword) async {
    final MailConnectResult result;
    try {
      result = await _api.connect(address, appPassword);
    } on PlatformException catch (error) {
      _log.warning('connect_failed code=${error.code}');
      return ConnectOutcome.failed;
    }
    final validity = result.uidValidity;
    final next = result.uidNext;
    if (result.problem == MailProblem.none && validity != null && next != null) {
      final now = _clock();
      await _store.save(
        BankMailbox(address: address, uidValidity: validity, lastUid: next - 1, connectedAt: now, checkedAt: now),
      );
      _log.info('mailbox connected');
      return ConnectOutcome.connected;
    }
    _log.info('connect refused problem=${result.problem.name}');
    return switch (result.problem) {
      MailProblem.wrongPassword || MailProblem.noPassword => ConnectOutcome.wrongPassword,
      MailProblem.notAllowed => ConnectOutcome.notAllowed,
      MailProblem.offline => ConnectOutcome.offline,
      _ => ConnectOutcome.failed,
    };
  }

  /// Forgets the app password and the mailbox. The cards it brought stay.
  Future<void> disconnect(String address) async {
    try {
      await _api.forget(address);
    } on PlatformException catch (error) {
      _log.warning('forget_failed code=${error.code}');
    }
    await _store.remove(address);
  }

  Future<void> openAppPasswords() => _api.openAppPasswords();

  /// Whether the check on open would read now, not skip.
  bool get dueOnOpen {
    final last = _lastAuto;
    return last == null || _clock().difference(last) >= autoGap;
  }

  /// The check when Loopd starts: skipped within [autoGap] of
  /// the last.
  Future<IngestReport> checkOnOpen() {
    final now = _clock();
    final last = _lastAuto;
    if (last != null && now.difference(last) < autoGap) return Future.value(const IngestReport());
    _lastAuto = now;
    return checkAll();
  }

  /// Reads every connected mailbox whose address is still an alert email.
  Future<IngestReport> checkAll() {
    final run = _queue.then((_) => _checkAll());
    // The report never waits for a picture; the next check does.
    _queue = run.then((_) => _fetchPictures()).catchError((Object error) {
      _log.warning('after_check_failed type=${error.runtimeType}');
    });
    return run;
  }

  /// Downloads each show's picture that is still missing (ADR 0023): once
  /// when its email came, and again at each check until it is here. When an
  /// email had no picture, from either app, its poster is looked for once on
  /// District's public movies page, by name, here on the phone.
  Future<void> _fetchPictures() async {
    String? page;
    for (final (:id, :title, :url) in await _shows.missingPictures()) {
      var address = url;
      if (address == null) {
        page ??= await _api.moviePage();
        if (page == null) return;
        address = findPoster(page, title);
        await _shows.setPictureUrl(id, address);
      }
      if (address == null || !isShowPicture(address)) continue;
      final fileId = await _api.savePicture(address);
      // Offline, most likely: the rest wait for the next check too.
      if (fileId == null) return;
      await _shows.setPicture(id, fileId);
    }
  }

  Future<IngestReport> _checkAll() async {
    final accounts = [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)];
    final inUse = alertEmailUses(accounts).keys.toSet();
    var report = const IngestReport();
    for (final mailbox in await _store.all()) {
      if (!inUse.contains(mailbox.address)) continue;
      report += await _check(mailbox);
    }
    return report;
  }

  Future<IngestReport> _check(BankMailbox mailbox) async {
    final MailFetchResult result;
    try {
      result = await _api.fetch(mailbox.address, mailbox.uidValidity, mailbox.lastUid);
    } on PlatformException catch (error) {
      _log.warning('fetch_failed code=${error.code}');
      await _store.save(mailbox.copyWith(trouble: MailboxTrouble.failed));
      return const IngestReport();
    }
    final trouble = switch (result.problem) {
      MailProblem.none => null,
      MailProblem.wrongPassword || MailProblem.noPassword || MailProblem.notAllowed => MailboxTrouble.password,
      MailProblem.offline => MailboxTrouble.offline,
      MailProblem.failed || MailProblem.unavailable => MailboxTrouble.failed,
    };
    if (trouble != null) {
      _log.info('check problem=${result.problem.name}');
      await _store.save(mailbox.copyWith(trouble: trouble));
      return const IngestReport();
    }
    final emails = [
      for (final message in result.messages)
        if (!message.isShow)
          IncomingEmail(
            address: mailbox.address,
            text: _cut(message.text),
            postedAt: DateTime.fromMillisecondsSinceEpoch(message.receivedAt),
            sender: message.sender,
          ),
    ];
    var report = emails.isEmpty ? const IngestReport() : await _inbox.ingestEmails(emails);
    for (final message in result.messages) {
      if (!message.isShow) continue;
      final added = await _shows.ingest(
        message.text,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(message.receivedAt),
      );
      if (added) report += const IngestReport(shows: 1);
    }
    // Saved only once the emails are in the inbox: a check cut short reads them again.
    await _store.save(
      mailbox.copyWith(
        uidValidity: result.uidValidity,
        lastUid: result.lastUid,
        checkedAt: _clock(),
        lastFound: report.added,
      ),
    );
    if (result.messages.isNotEmpty) {
      _log.info('checked read=${result.messages.length} added=${report.added} shows=${report.shows}');
    }
    return report;
  }

  /// The payment is at the top of an alert email; the rest is advice.
  static String _cut(String text) {
    final trimmed = text.trim();
    return trimmed.length <= CaptureInboxEngine.emailMax ? trimmed : trimmed.substring(0, CaptureInboxEngine.emailMax);
  }
}

@Riverpod(keepAlive: true)
BankMailboxes bankMailboxes(Ref ref) => BankMailboxes(
  MailApi(),
  BankMailboxStore(ref.watch(appDatabaseProvider)),
  ref.watch(captureInboxEngineProvider),
  ref.watch(ledgerEngineProvider),
  ref.watch(showsEngineProvider),
);

/// The mailboxes as the Bank emails sheet and More show them. Refreshed
/// after each change and each check.
@Riverpod(keepAlive: true)
class MailboxViews extends _$MailboxViews {
  @override
  Future<List<MailboxView>> build() => ref.watch(bankMailboxesProvider).views();

  Future<ConnectOutcome> connect(String address, String appPassword) async {
    final outcome = await ref.read(bankMailboxesProvider).connect(address, appPassword);
    ref.invalidateSelf();
    return outcome;
  }

  Future<void> disconnect(String address) async {
    await ref.read(bankMailboxesProvider).disconnect(address);
    ref.invalidateSelf();
  }

  /// Check now, or the check on open. While a connected mailbox is read,
  /// [mailCheckingProvider] is true.
  Future<IngestReport> check({bool onOpen = false}) async {
    final mailboxes = ref.read(bankMailboxesProvider);
    final views = await future.catchError((Object _) => const <MailboxView>[]);
    final checking = ref.read(mailCheckingProvider.notifier);
    final reading = (!onOpen || mailboxes.dueOnOpen) && views.any((view) => view.connected && !view.needsPassword);
    if (reading) checking.set(on: true);
    try {
      final report = onOpen ? await mailboxes.checkOnOpen() : await mailboxes.checkAll();
      ref.invalidateSelf();
      return report;
    } finally {
      if (reading) checking.set(on: false);
    }
  }
}

/// Whether bank emails are being read from Gmail now. Today shows a
/// shimmer where the payments to confirm go meanwhile, so a card found in
/// an email does not appear from nowhere (owner, 12 Dec 2026).
@Riverpod(keepAlive: true)
class MailChecking extends _$MailChecking {
  @override
  bool build() => false;

  void set({required bool on}) => state = on;
}

/// Whether Gmail may still tell of a payment that seems late: a connected
/// mailbox is being read, or was not read yet on [today]. A mailbox that
/// could not be read says nothing more. Until then the Agenda does not say
/// "Not seen yet" (owner, 26 Dec 2026).
@riverpod
bool mailMayTell(Ref ref, DateTime today) {
  if (!ref.watch(bankEmailsAvailableProvider)) return false;
  if (ref.watch(mailCheckingProvider)) return true;
  final views = ref.watch(mailboxViewsProvider);
  if (views.isLoading && !views.hasValue) return true;
  return (views.value ?? const []).any((view) => view.isUnreadOn(today) && view.mailbox!.trouble == null);
}
