import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/journey_platform.dart';
import '../../core/settings/setup_setting.dart';
import '../../features/app_lock/app_lock.dart';
import 'capture_button_visibility.dart';
import 'setup_sheet.dart';

/// Opens Set up Loopd by itself, once: after the first name is given, or
/// after a restore (Phase 14, part 3). It is the outermost host, so its sheet
/// is open before the others look for something to ask, and they wait.
class SetupHost extends ConsumerStatefulWidget {
  const SetupHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SetupHost> createState() => _SetupHostState();
}

class _SetupHostState extends ConsumerState<SetupHost> {
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    final reason = ref.read(pendingSetupProvider);
    if (_opened || !mounted || reason == null || !ref.read(journeyPlatformProvider).isAvailable) return;
    if (ref.read(appLockProvider).locked || ref.read(openOverlaysProvider) > 0) return;
    _opened = true;
    final pending = ref.read(pendingSetupProvider.notifier);
    await openSetup(context, reason: reason);
    // Only now: Android may stop Loopd while its settings are open.
    await pending.finish();
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(appLockProvider.select((lock) => lock.locked), (_, _) => _open())
      ..listen(openOverlaysProvider, (_, _) => _open());
    return widget.child;
  }
}
