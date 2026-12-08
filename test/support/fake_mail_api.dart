import 'package:loopd/core/platform/platform_api.g.dart';

/// The mail notification bridge without a phone: a tray of made-up bank
/// emails, and a reader that connects after [connectAfter] checks.
class FakeMailApi extends MailApi {
  FakeMailApi({List<MailNotice>? tray}) : tray = tray ?? [];

  final List<MailNotice> tray;
  MailAccess access = MailAccess.granted;
  bool connected = true;

  /// How many connection checks after a reconnect it takes to connect; null
  /// never connects.
  int? connectAfter = 1;
  int _checks = 0;
  int reconnects = 0;
  int releases = 0;
  int settingsOpened = 0;
  int appInfoOpened = 0;
  int mailOpened = 0;
  bool hasGmail = true;

  /// The addresses the last tray read asked for.
  List<String>? askedFor;

  @override
  Future<MailAccess> mailAccess() async => access;

  @override
  Future<void> openMailAccessSettings() async => settingsOpened++;

  @override
  Future<void> openAppInfo() async => appInfoOpened++;

  @override
  Future<bool> openMailApp() async {
    mailOpened++;
    return hasGmail;
  }

  @override
  Future<bool> isReaderConnected() async {
    if (!connected && reconnects > 0 && connectAfter != null && ++_checks >= connectAfter!) connected = true;
    return connected;
  }

  @override
  Future<void> reconnectReader() async => reconnects++;

  @override
  Future<void> releaseReader() async {
    releases++;
    connected = false;
  }

  @override
  Future<List<MailNotice>> readMailTray(List<String> addresses) async {
    askedFor = addresses;
    if (!connected) return [];
    return [
      for (final notice in tray)
        if (addresses.contains(notice.address)) notice,
    ];
  }
}

/// A made-up YES Bank card alert, as Gmail's notification holds it.
MailNotice sampleMail({String address = 'asha.k@example.com', String key = 'k1', String? text}) => MailNotice(
  key: key,
  postedAt: DateTime(2026, 12, 8, 13, 32).millisecondsSinceEpoch,
  address: address,
  sender: 'YES BANK Alerts',
  text:
      text ??
      'Dear Customer, INR 249.00 spent on YES BANK Card X4417 @UPI_ZEPTO MARKETPLACE 08-12-2026 01:31:22 pm. '
          'Avl Lmt INR 1,23,456.00.',
);
