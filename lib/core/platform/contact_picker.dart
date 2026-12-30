import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../security/device_auth.dart';
import 'platform_api.g.dart';

part 'contact_picker.g.dart';

final _log = Logger('core.contacts');

/// The phone's own contact picker, which needs no contacts permission. Only
/// the name is read. Android only (iOS: Coming Soon).
class ContactPicker {
  ContactPicker([ContactApi? api]) : _api = api ?? ContactApi();

  final ContactApi _api;

  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  /// The name picked, or null. App lock does not count this as being away.
  Future<String?> pickName() => OutsideActivity.during(() async {
    try {
      return await _api.pickName();
    } on PlatformException catch (error, stack) {
      _log.warning('pick_failed', error, stack);
      return null;
    }
  });
}

@Riverpod(keepAlive: true)
ContactPicker contactPicker(Ref ref) => ContactPicker();
