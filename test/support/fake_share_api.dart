import 'package:loopd/core/platform/platform_api.g.dart';

/// Text shared from another app, without a phone.
class FakeShareApi extends ShareApi {
  String? text;

  /// What was shared from Loopd.
  final shared = <String>[];

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<String?> takeText() async {
    final taken = text;
    text = null;
    return taken;
  }
}
