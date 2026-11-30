import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/profile_name_setting.dart';
import 'name_screen.dart';

/// Shows the name screen until the owner has given their name, then [child].
/// It sits inside App lock, so a locked Loopd asks for nothing.
class NameGate extends ConsumerWidget {
  const NameGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(profileNameProvider) != null) return child;
    // This is above the app's navigator, and a text field needs an overlay
    // for its cursor handles and menu.
    return Overlay.wrap(child: const NameScreen());
  }
}
