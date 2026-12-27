import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/settings/profile_answers_setting.dart';
import '../../features/app_lock/app_lock.dart';
import '../../features/profile/profile.dart';
import 'capture_button_visibility.dart';

/// Each time Loopd starts, makes the menu on its icon match the saved links,
/// which a restore may have brought, and asks for the links once (Phase 12,
/// part 2, 28d). While Loopd is locked, asking waits.
class LinksHost extends ConsumerStatefulWidget {
  const LinksHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LinksHost> createState() => _LinksHostState();
}

class _LinksHostState extends ConsumerState<LinksHost> {
  @override
  void initState() {
    super.initState();
    // Only Android has the menu.
    if (defaultTargetPlatform != TargetPlatform.android) return;
    ref.read(profileAnswersSettingProvider.notifier).syncIconMenu().ignore();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<void> _ask() async {
    final store = ProfileAnswersStore(ref.read(appDatabaseProvider));
    if (await store.linksAsked()) return;
    final answers = await store.load();
    if (answers.linkedIn != null || answers.gitHub != null) return;
    // Never over another sheet: the next start asks then.
    if (!mounted || ref.read(appLockProvider).locked || ref.read(openOverlaysProvider) > 0) return;
    // Before it shows, so closing it in any way is an answer.
    await store.markLinksAsked();
    if (mounted) await showAddLinksSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider.select((lock) => lock.locked), (_, locked) {
      if (!locked && defaultTargetPlatform == TargetPlatform.android) _ask();
    });
    return widget.child;
  }
}
