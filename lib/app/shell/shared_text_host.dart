import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../core/platform/platform_api.g.dart';
import '../../core/platform/shared_text.dart';
import '../../features/accounts/accounts.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/expenses/expenses.dart';
import 'open_planner.dart';

final _log = Logger('app.shared_text');

/// Opens Save to Loopd (mockup 8c) with text shared from another app, or
/// chosen with "Save to Loopd" in a text-selection menu (Phase 7, part 4;
/// until then it opened the paste sheet, owner, 30 Nov 2026). While Loopd is
/// locked, the text waits on the Kotlin side, in memory only, and this runs
/// again once Loopd is unlocked.
///
/// Add expense in the icon's menu comes the same way, and opens the empty form
/// (owner, 30 Dec 2026). Speak there, and the quick settings tile, calls
/// [onSpeak] (canvas 42g; owner, 1 Jan 2027).
///
/// It sits inside the shell, so it has a page to open the sheet over.
class SharedTextHost extends ConsumerStatefulWidget {
  const SharedTextHost({required this.onSpeak, required this.child, super.key});

  final VoidCallback onSpeak;
  final Widget child;

  @override
  ConsumerState<SharedTextHost> createState() => _SharedTextHostState();
}

class _SharedTextHostState extends ConsumerState<SharedTextHost> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _take);
    WidgetsBinding.instance.addPostFrameCallback((_) => _take());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _take() async {
    // After the lock has had its turn to come back.
    await Future<void>.delayed(Duration.zero);
    if (!mounted || defaultTargetPlatform != TargetPlatform.android || ref.read(appLockProvider).locked) return;
    final SharedTextInfo? shared;
    final bool addExpense;
    final bool speak;
    try {
      final api = ref.read(shareApiProvider);
      shared = await api.takeText();
      addExpense = await api.takeAddExpense();
      speak = await api.takeSpeak();
    } on PlatformException catch (error) {
      _log.warning('take_failed code=${error.code}');
      return;
    }
    if (shared != null && mounted) await openSaveToLoopd(context, shared);
    if (speak && mounted) widget.onSpeak();
    if (addExpense && mounted) {
      await showExpenseSheet(context, onAddAccount: (context, kind) => showAddAccountSheet(context, kind: kind));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider.select((lock) => lock.locked), (_, locked) {
      if (!locked) _take();
    });
    return widget.child;
  }
}
