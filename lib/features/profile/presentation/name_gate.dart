import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/profile_name_setting.dart';
import 'name_screen.dart';

/// Shows the name screen until the owner has given their name, then [child].
/// It sits inside App lock, so a locked Loopd asks for nothing.
class NameGate extends ConsumerStatefulWidget {
  const NameGate({required this.onRestore, required this.child, super.key});

  /// Opens Restore from a backup, from the name screen (31).
  final void Function(BuildContext context) onRestore;
  final Widget child;

  @override
  ConsumerState<NameGate> createState() => _NameGateState();
}

class _NameGateState extends ConsumerState<NameGate> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Android's back closes the restore sheet: the app's router, which handles
  // back everywhere else, is not there yet.
  @override
  Future<bool> didPopRoute() async => await _navigator.currentState?.maybePop() ?? false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(profileNameProvider) != null) return widget.child;
    // This is above the app's navigator: the restore sheet needs one, and
    // the text field an overlay for its cursor handles and menu.
    return HeroControllerScope.none(
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (_) =>
            PageRouteBuilder<void>(pageBuilder: (_, _, _) => NameScreen(onRestore: widget.onRestore)),
      ),
    );
  }
}
