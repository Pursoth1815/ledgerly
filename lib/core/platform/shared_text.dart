import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'platform_api.g.dart';

part 'shared_text.g.dart';

/// Text shared to Loopd from another app, and shared from Loopd. Android only
/// (iOS: Coming Soon).
@Riverpod(keepAlive: true)
ShareApi shareApi(Ref ref) => ShareApi();
