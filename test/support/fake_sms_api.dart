import 'package:loopd/core/platform/platform_api.g.dart';

/// The SMS bridge without a phone: access answers in turn, and an inbox of
/// made-up messages.
class FakeSmsApi extends SmsApi {
  FakeSmsApi({List<SmsAccess>? answers, List<InboxSms>? inbox})
    : _answers = answers ?? [SmsAccess.granted],
      inbox = inbox ?? [];

  final List<SmsAccess> _answers;
  final List<InboxSms> inbox;
  SmsAccess access = SmsAccess.denied;
  int appInfoOpened = 0;

  @override
  Future<SmsAccess> smsAccess() async => access;

  @override
  Future<SmsAccess> requestSmsAccess() async {
    access = _answers.length > 1 ? _answers.removeAt(0) : _answers.single;
    return access;
  }

  @override
  Future<void> openAppInfo() async => appInfoOpened++;

  @override
  Future<int> countInbox(int sinceMillis) async => inbox.where((m) => m.receivedAt > sinceMillis).length;

  @override
  Future<List<InboxSms>> readInbox(int sinceMillis, int afterId, int limit) async {
    final newer =
        inbox.where((m) => m.receivedAt > sinceMillis || (m.receivedAt == sinceMillis && m.id > afterId)).toList()
          ..sort((a, b) => a.receivedAt != b.receivedAt ? a.receivedAt.compareTo(b.receivedAt) : a.id.compareTo(b.id));
    return newer.take(limit).toList();
  }
}

/// Made-up bank messages, one per bank style, received in November 2026.
List<InboxSms> sampleInbox() {
  var id = 0;
  InboxSms sms(String address, String body, DateTime at) =>
      InboxSms(id: ++id, address: address, body: body, receivedAt: at.millisecondsSinceEpoch);
  return [
    sms(
      'AX-YESBNK-S',
      'INR 705.00 spent on YES BANK Card X4417 @UPI_STATE TRANSPORT CO 14-11-2026 10:39:21 am.',
      DateTime(2026, 11, 14, 10, 40),
    ),
    sms(
      'AX-YESBNK-S',
      'INR 1,499.00 spent on YES BANK Card X9021 @UPI_SHOE SHOP 11-11-2026 06:00:00 pm.',
      DateTime(2026, 11, 11, 18, 1),
    ),
    sms(
      'VM-FEDBNK-S',
      'Rs 62.00 debited from your A/c XX2210 to VPA malabarcorn@okaxis on 13-11-2026 10:29. UPI Ref No 456712398765',
      DateTime(2026, 11, 13, 10, 30),
    ),
    sms(
      'AD-FEDBNK-S',
      'Rs.2000 withdrawn at ATM S1AN0000 from A/c XX2210 on 12-Nov-26 18:05.',
      DateTime(2026, 11, 12, 18, 6),
    ),
    // October: outside "November".
    sms(
      'AX-YESBNK-S',
      'INR 300.00 spent on YES BANK Card X4417 @UPI_CAFE 20-10-2026 09:00:00 am.',
      DateTime(2026, 10, 20, 9, 1),
    ),
    // A phone number and an OTP are never read.
    sms('AD-HDFCBK-S', '123456 is your OTP for a txn of Rs 499.00. Do not share it.', DateTime(2026, 11, 14, 9)),
  ];
}
