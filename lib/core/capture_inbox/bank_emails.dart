import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bank_emails.g.dart';

/// Whether this build can read bank emails from the mail app's
/// notifications: Android's personal build only (Phase 6, ADR 0018). The
/// store build and iOS never can. `bootstrap()` overrides it from the build
/// flavour.
@Riverpod(keepAlive: true)
bool bankEmailsAvailable(Ref ref) => false;
