import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../background/background_job.dart';
import '../database/app_database.dart';
import '../errors/app_exception.dart';
import '../ledger/ledger_engine.dart';
import '../ledger/ledger_types.dart';
import '../platform/platform_api.g.dart';
import '../settings/notice_setting.dart';
import 'capture_inbox_engine.dart';
import 'capture_types.dart';
import 'payment_notices.dart';

part 'payment_notifier.g.dart';

final _log = Logger('core.payment_notices');

/// Payment notifications (proposal section 5, ADR 0008): announces what was
/// just detected, keeps what is showing the same as the Review Inbox, and
/// does what a button asks.
///
/// A notification never decides anything. Its button acts only when the
/// inbox still says exactly what the notification said; otherwise nothing is
/// changed and the current one is shown.
class PaymentNotifier {
  PaymentNotifier(this._api, this._inbox, this._ledger, this._settings, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final NoticeApi _api;
  final CaptureInboxEngine _inbox;
  final LedgerEngine _ledger;
  final NoticeSettingStore _settings;
  final DateTime Function() _clock;

  /// How many are announced at once, the newest ones. The others still wait
  /// in the Review Inbox.
  static const maxAtOnce = 10;

  Future<void> _queue = Future.value();

  // Only Android has them (iOS: Coming Soon).
  bool get _supported => defaultTargetPlatform == TargetPlatform.android;

  /// One at a time, so two changes never show over each other.
  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _queue.then((_) => work());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<Map<String, InboxNotice>> _current() async {
    final accounts = [...await _ledger.accounts(AccountKind.bank), ...await _ledger.accounts(AccountKind.creditCard)];
    final notices = noticesOf(
      await _inbox.view(),
      accounts: {for (final account in accounts) account.id: account},
      categories: {for (final category in await _ledger.categories()) category.id: category},
    );
    return {for (final notice in notices) notice.notice.id: notice};
  }

  /// Call before reading new messages: the first time, only what is detected
  /// from now on is announced, never what already waits.
  Future<void> start() async {
    if (await _settings.seenUntil() == null) await _settings.saveSeenUntil(_now - 1);
  }

  /// Announces what was detected since the last time. While Loopd is on the
  /// screen nothing new is shown, because Today already shows the card.
  /// Returns how many were announced.
  Future<int> announce({required bool Function() isOnScreen}) => _inTurn(() async {
    if (!_supported) return 0;
    // A clock that was set back must not keep everything quiet.
    final saved = await _settings.seenUntil() ?? _now;
    final since = saved > _now ? _now - 1 : saved;
    final found = await _inbox.detectedAfter(since);
    var fresh = const <PaymentNotice>[];
    if (!isOnScreen() && found.ids.isNotEmpty) {
      fresh = [
        for (final notice in (await _current()).values)
          if (notice.itemIds.any(found.ids.contains)) notice.notice,
      ]..sort((a, b) => a.at.compareTo(b.at));
      if (fresh.length > maxAtOnce) fresh = fresh.sublist(fresh.length - maxAtOnce);
      if (fresh.isNotEmpty) await _api.show(fresh, false);
      // Loopd was opened meanwhile, and may have cleared them already.
      if (isOnScreen()) await _api.cancel([for (final notice in fresh) notice.id]);
    }
    await _refresh();
    // Last, so a job that is cut short announces them the next time.
    if (found.newest != saved) await _settings.advanceSeenUntil(found.newest, now: _now);
    return fresh.length;
  });

  /// The owner is looking at Loopd, unlocked: what waits now is not announced
  /// later, and every payment notification goes away (owner, 30 Nov 2026).
  /// The payments themselves still wait on Today and in the Review Inbox.
  Future<void> markSeen() => _inTurn(() async {
    await _settings.advanceSeenUntil(_now, now: _now);
    if (!_supported) return;
    final shown = await _api.shown();
    if (shown.isNotEmpty) await _api.cancel([for (final notice in shown) notice.id]);
  });

  /// Makes what is showing the same as the inbox: what was dealt with goes
  /// away, and what changed is updated without a sound.
  Future<void> refresh() => _inTurn(() async {
    if (_supported) await _refresh();
  });

  Future<void> _refresh() async {
    final shown = await _api.shown();
    if (shown.isEmpty) return;
    final current = await _current();
    final gone = [
      for (final notice in shown)
        if (!current.containsKey(notice.id)) notice.id,
    ];
    final changed = [
      for (final notice in shown)
        if (current[notice.id] case final now? when now.notice.version != notice.version) now.notice,
    ];
    if (gone.isNotEmpty) await _api.cancel(gone);
    if (changed.isNotEmpty) await _api.show(changed, true);
  }

  /// Does what a button asked, only if the inbox still says what the
  /// notification said. True when it was done. When it was not, and the item
  /// still waits, the current notification is shown again, so nothing looks
  /// saved that is not.
  Future<bool> act(NoticeCommand command) => _inTurn(() async {
    var done = false;
    try {
      done = await _inbox.together(() => _act(command));
    } on InboxException catch (error) {
      _log.info('action_refused reason=${error.failure.name}');
    } on LedgerException catch (error) {
      _log.warning('action_refused reason=${error.failure.name}');
    }
    if (!_supported) return done;
    if (!done) {
      final now = (await _current())[command.id];
      if (now != null) await _api.show([now.notice], false);
    }
    await _refresh();
    return done;
  });

  Future<bool> _act(NoticeCommand command) async {
    final now = (await _current())[command.id];
    if (now == null || now.notice.version != command.version) return false;
    final tone = now.notice.tone;
    switch (command.action) {
      case NoticeAction.looksGood:
        if (tone != NoticeTone.ready) return false;
        await _inbox.confirm(command.id);
      case NoticeAction.delete:
        // A payment, ready or to review (owner, 6 Dec 2026). "Self
        // transfer?" goes with the message that matched it.
        if (tone != NoticeTone.ready && tone != NoticeTone.review) return false;
        final pair = (await _inbox.view()).pairs.where((pair) => pair.out.id == command.id).firstOrNull;
        if (pair == null) {
          await _inbox.deleteItem(command.id);
        } else {
          await _inbox.dismissPair(pair);
        }
      case NoticeAction.dismiss when now.notice.answer == NoticeAction.dismiss:
        // A card bill paid more (B6): not saved as a spend.
        await _inbox.dismiss(command.id);
      case NoticeAction.dismiss:
        if (tone == NoticeTone.ready || tone == NoticeTone.review) return false;
        final pair = (await _inbox.view()).pairs.where((pair) => pair.out.id == command.id).firstOrNull;
        if (pair == null) {
          await _inbox.dismiss(command.id);
        } else {
          await _inbox.dismissPair(pair);
        }
      case NoticeAction.selfTransfer:
        // Only where it was offered: "Yes, a self transfer" in the app.
        if (now.notice.answer != NoticeAction.selfTransfer) return false;
        final pair = (await _inbox.view()).pairs.where((pair) => pair.out.id == command.id).firstOrNull;
        if (pair == null) return false;
        await _inbox.dismissPair(pair);
    }
    return true;
  }

  /// What is still to be set up on this phone, each asked once.
  Future<NoticeSetup> nextSetup() async => _supported ? _api.nextSetup() : NoticeSetup.none;

  Future<void> askPermission() => _api.askPermission();

  Future<void> lockScreenExplained() => _api.lockScreenExplained();

  /// Opens Loopd's notifications in the phone's settings.
  Future<void> openSettings() => _api.openSettings();

  /// What a notification opened Loopd for; see [NoticeApi.takeOpened].
  Future<String?> takeOpened() async => _supported ? _api.takeOpened() : null;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;
}

/// A tapped button, as the job gets it: `looksGood:<item id>:<version>`.
/// Random ids and codes only.
class NoticeCommand {
  const NoticeCommand(this.action, this.id, this.version);

  final NoticeAction action;
  final String id;
  final String version;

  /// Null when [payload] is not one.
  static NoticeCommand? parse(String? payload) {
    final parts = payload?.split(':');
    if (parts == null || parts.length != 3 || parts.any((part) => part.isEmpty)) return null;
    final action = NoticeAction.values.where((action) => action.name == parts[0]).firstOrNull;
    return action == null ? null : NoticeCommand(action, parts[1], parts[2]);
  }
}

/// The background job a notification's button starts (ADR 0013). Running it
/// twice is safe: the second time the item no longer waits.
class NoticeActionJob implements BackgroundJob {
  NoticeActionJob(this._notifier);

  final PaymentNotifier _notifier;

  @override
  String get kind => 'notice.act';

  @override
  Future<JobResult> run(JobRun run) async {
    final command = NoticeCommand.parse(run.payload);
    if (command == null) return JobResult(outcome: JobOutcome.failed, detail: 'reason=bad_payload');
    final done = await _notifier.act(command);
    return JobResult(outcome: JobOutcome.done, detail: 'action=${command.action.name} changed=$done');
  }
}

/// The notifier for an engine that has only the database (the headless one).
PaymentNotifier paymentNotifierFor(AppDatabase database) {
  final ledger = LedgerEngine(database);
  return PaymentNotifier(NoticeApi(), CaptureInboxEngine(database, ledger), ledger, NoticeSettingStore(database));
}

@Riverpod(keepAlive: true)
PaymentNotifier paymentNotices(Ref ref) => PaymentNotifier(
  NoticeApi(),
  ref.watch(captureInboxEngineProvider),
  ref.watch(ledgerEngineProvider),
  NoticeSettingStore(ref.watch(appDatabaseProvider)),
);
