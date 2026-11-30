import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../core/capture_inbox/capture_inbox_engine.dart';
import '../../core/capture_inbox/payment_notifier.dart';
import '../../core/platform/platform_api.g.dart';
import '../../core/routing/route_paths.dart';
import '../../core/security/device_auth.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/review/review.dart';
import '../config/app_config.dart';
import 'capture_button_visibility.dart';
import 'open_review.dart';

final _log = Logger('app.payment_notices');

/// The app's side of payment notifications (ADR 0008), in the personal build
/// only:
/// - opens what a notification's Review was about, once Loopd is unlocked;
/// - clears the payment notifications once Loopd is open and unlocked;
/// - keeps what is showing the same as the Review Inbox;
/// - once SMS detection is on, asks Android to allow notifications, then
///   explains the lock screen, each once (owner, 30 Nov 2026).
///
/// It sits inside the shell, so it has a page to open sheets over, and only
/// exists once the owner has given their name.
class PaymentNoticeHost extends ConsumerStatefulWidget {
  const PaymentNoticeHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PaymentNoticeHost> createState() => _PaymentNoticeHostState();
}

class _PaymentNoticeHostState extends ConsumerState<PaymentNoticeHost> {
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;

  /// Loopd came to the screen, or was unlocked, and its notifications have
  /// not been cleared for that yet. Not for every sheet that closes.
  bool _cameToFront = true;

  /// Something happened while it was busy, such as a tap on a notification.
  bool _again = false;

  // Once each while Loopd runs, whatever comes back from the phone: an
  // interrupted question is not an answer, and must not be asked in a loop.
  bool _asked = false;
  bool _explained = false;

  bool get _personal => ref.read(appConfigProvider).distribution == Distribution.personal;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onShown);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onFront());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _onShown() {
    _cameToFront = true;
    return _onFront();
  }

  /// Loopd is on the screen. While it is locked, what was opened is left
  /// where it is, and this runs again once it is unlocked.
  Future<void> _onFront() async {
    // After the lock has had its turn to come back.
    await Future<void>.delayed(Duration.zero);
    if (!mounted || !_personal || ref.read(appLockProvider).locked) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      final notifier = ref.read(paymentNoticesProvider);
      final target = await _quietly(notifier.takeOpened);
      if (_cameToFront) {
        _cameToFront = false;
        await _quietly(notifier.markSeen);
      }
      if (target != null && mounted) {
        // What the owner came for comes first; setup waits for it to close.
        await _open(target);
      } else {
        await _setUp(notifier);
      }
    } finally {
      _busy = false;
    }
    if (_again) {
      _again = false;
      await _onFront();
    }
  }

  /// Asks for what is still missing, never over another sheet.
  Future<void> _setUp(PaymentNotifier notifier) async {
    if (!await ref.read(smsCaptureOnProvider.future) || !mounted || !_canSetUp) return;
    var step = await _quietly(notifier.nextSetup);
    if (step == NoticeSetup.permission && !_asked) {
      if (!mounted || !_canSetUp) return;
      _asked = true;
      // Only while Android's question is up: any longer, and App lock would
      // miss the owner leaving.
      await _quietly(() => OutsideActivity.during(notifier.askPermission));
      step = await _quietly(notifier.nextSetup);
    }
    if (step != NoticeSetup.lockScreen || _explained || !mounted || !_canSetUp) return;
    _explained = true;
    // Not awaited: a notification can still be opened over it.
    _explainLockScreen(notifier).ignore();
  }

  Future<void> _explainLockScreen(PaymentNotifier notifier) async {
    final open = await showLockScreenSheet(context);
    await _quietly(notifier.lockScreenExplained);
    if (open) await _quietly(notifier.openSettings);
  }

  bool get _canSetUp => !ref.read(appLockProvider).locked && ref.read(openOverlaysProvider) == 0;

  Future<void> _open(String target) async {
    if (target == openInboxTarget) {
      // Every open page, because the URI does not include pushed ones.
      final open = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
      if (!open.any((match) => match.matchedLocation == RoutePaths.review)) context.push(RoutePaths.review).ignore();
      return;
    }
    // Not awaited: it lasts as long as its sheet is open.
    openInboxItem(context, target, onReview: openReviewItem, onAddAccount: addAccountFromReview).ignore();
  }

  Future<T?> _quietly<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on PlatformException catch (error) {
      _log.warning('notices_failed code=${error.code}');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_personal) {
      ref
        ..listen(inboxViewProvider, (_, next) {
          if (next.hasValue) _quietly(ref.read(paymentNoticesProvider).refresh);
        })
        ..listen(smsCaptureOnProvider, (previous, next) {
          if (previous?.value == false && next.value == true) _onFront();
        })
        ..listen(appLockProvider.select((lock) => lock.locked), (_, locked) {
          if (!locked) _onShown();
        })
        // The last sheet closed, such as the SMS setup: setup can go on.
        ..listen(openOverlaysProvider, (_, open) {
          if (open == 0) _onFront();
        });
    }
    return widget.child;
  }
}

/// What a tap on the group opens (see `NoticeApi.takeOpened`).
const openInboxTarget = 'inbox';
