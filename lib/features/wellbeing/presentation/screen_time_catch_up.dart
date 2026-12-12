import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/platform/usage_platform.dart';
import '../../../core/wellbeing/wellbeing_engine.dart';
import 'providers/screen_time_providers.dart';

final _log = Logger('wellbeing.catch_up');

/// Saves Screen time's finished days each time Loopd starts and each time it
/// comes back to the screen (Phase 9, part 2), and keeps the daily job set
/// while usage access is on. HiOS freezes Loopd and holds background work,
/// so the job alone cannot be relied on. Nothing happens on iOS.
class ScreenTimeCatchUp extends ConsumerStatefulWidget {
  const ScreenTimeCatchUp({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ScreenTimeCatchUp> createState() => _ScreenTimeCatchUpState();
}

class _ScreenTimeCatchUpState extends ConsumerState<ScreenTimeCatchUp> {
  late final AppLifecycleListener _lifecycle;
  bool? _jobOn;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _catchUp);
    WidgetsBinding.instance.addPostFrameCallback((_) => _catchUp());
  }

  Future<void> _catchUp() async {
    final platform = ref.read(usagePlatformProvider);
    if (!platform.isAvailable) return;
    try {
      final saved = await ref.read(wellbeingEngineProvider).catchUp(ref.read(screenTimeClockProvider)());
      final on = saved != null;
      if (_jobOn != on) {
        await platform.keepDailySave(on: on);
        _jobOn = on;
      }
    } on PlatformException catch (error) {
      _log.warning('catch_up_failed code=${error.code}');
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
