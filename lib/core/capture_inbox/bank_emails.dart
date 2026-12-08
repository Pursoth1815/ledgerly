import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bank_emails.g.dart';

/// Whether this build reads bank alert emails (Phase 6): Android's personal
/// build only. The store build and iOS never do. `bootstrap()` overrides it
/// from the build flavour. Reading Gmail's notifications was tried and
/// removed (owner, 8 Dec 2026): HiOS stops Gmail, so they often never come.
@Riverpod(keepAlive: true)
bool bankEmailsAvailable(Ref ref) => false;
