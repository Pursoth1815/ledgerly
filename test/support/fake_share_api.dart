import 'package:loopd/core/platform/platform_api.g.dart';

/// Text shared from another app, without a phone.
class FakeShareApi extends ShareApi {
  String? text;

  @override
  Future<String?> takeText() async {
    final shared = text;
    text = null;
    return shared;
  }
}
