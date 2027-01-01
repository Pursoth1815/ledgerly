import 'dart:async';

import 'package:flutter/foundation.dart';

import '../security/device_auth.dart';
import 'platform_api.g.dart';

/// Loopd's ear: the phone's speech app (Google's) turns what is said into
/// words online. Android only (iOS: Coming Soon).
class Voice implements VoiceWordsApi {
  Voice._() {
    VoiceWordsApi.setUp(this);
  }

  static final instance = Voice._();

  final _api = VoiceApi();

  static bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  /// The words so far, while [listen] runs.
  final words = ValueNotifier('');

  /// How loud it is, 0 to 1.
  final level = ValueNotifier<double>(0);

  /// Listens in [language] ("en-IN" or "ta-IN"), through short pauses. Gives
  /// what was heard, the best reading first; none when nothing was. App lock does not count Android's microphone
  /// question as being away.
  Future<List<String>> listen(String language) {
    words.value = '';
    level.value = 0;
    final heard = _api.listen(language);
    // Not waited for: it stays set a little longer than the listening.
    OutsideActivity.during(() => heard).ignore();
    return heard;
  }

  /// Ends it with the words so far.
  Future<void> stop() => _api.stop();

  Future<void> cancel() => _api.cancel();

  @override
  void onWords(String text) => words.value = text;

  @override
  void onLevel(double level) => this.level.value = level;
}
