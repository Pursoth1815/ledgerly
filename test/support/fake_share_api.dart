import 'package:flutter/services.dart';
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

  /// Pictures shared from Loopd, each with its text.
  final pictures = <(Uint8List, String)>[];

  @override
  Future<void> sharePicture(String name, Uint8List png, String text) async => pictures.add((png, text));

  /// Loopd Tester is packed in this build, and how often it was shared.
  bool hasTester = true;
  int testerShared = 0;

  @override
  Future<bool> shareTesterApp() async {
    if (hasTester) testerShared++;
    return hasTester;
  }

  /// What was copied, and which of it was private.
  final copied = <String>[];
  final private = <String>[];

  /// Copying fails, as when Android refuses.
  bool copyFails = false;

  /// The links in the icon's menu: LinkedIn's and GitHub's. Null until set.
  (String?, String?)? links;

  @override
  Future<void> copyText(String text, bool private) async {
    if (copyFails) throw PlatformException(code: 'refused');
    copied.add(text);
    if (private) this.private.add(text);
  }

  @override
  Future<void> setCopyLinks(String? linkedIn, String? gitHub) async => links = (linkedIn, gitHub);

  /// Apps opened from Loopd, and whether Android can open them.
  final openedApps = <(String, String)>[];
  bool canOpen = true;

  @override
  Future<bool> openApp(String packageName, String page) async {
    openedApps.add((packageName, page));
    return canOpen;
  }

  /// The apps on the phone, and the ones started.
  final startedApps = <String>[];

  @override
  Future<Map<String, String>> apps() async => {'Google Maps': 'maps', 'WhatsApp': 'whatsapp'};

  @override
  Future<bool> startApp(String packageName) async {
    startedApps.add(packageName);
    return canOpen;
  }

  /// "Add expense" in the icon's menu was tapped.
  bool addExpense = false;

  @override
  Future<bool> takeAddExpense() async {
    final taken = addExpense;
    addExpense = false;
    return taken;
  }

  /// "Speak" in the icon's menu, or the quick settings tile, was tapped.
  bool speak = false;

  @override
  Future<bool> takeSpeak() async {
    final taken = speak;
    speak = false;
    return taken;
  }

  @override
  Future<SharedTextInfo?> takeText() async {
    final taken = text;
    text = null;
    return taken == null ? null : SharedTextInfo(text: taken, selected: selected);
  }
}
