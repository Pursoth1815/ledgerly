import 'package:loopd/core/platform/platform_api.g.dart';

/// Text shared from another app, without a phone.
class FakeShareApi extends ShareApi {
  String? text;

  /// The text came from "Save to Loopd" in a text-selection menu.
  bool selected = false;

  /// What was shared from Loopd.
  final shared = <String>[];

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<SharedTextInfo?> takeText() async {
    final taken = text;
    text = null;
    return taken == null ? null : SharedTextInfo(text: taken, selected: selected);
  }
}
