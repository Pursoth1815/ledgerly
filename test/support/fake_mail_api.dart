import 'package:loopd/core/platform/platform_api.g.dart';

/// The Gmail bridge without a phone or a network: one made-up mailbox whose
/// emails are numbered by UID, and the app passwords Gmail would accept.
class FakeMailApi extends MailApi {
  FakeMailApi({this.uidValidity = 7, this.accepted = const {'abcdefghijklmnop'}});

  int uidValidity;

  /// App passwords Gmail accepts; any other is a wrong password.
  Set<String> accepted;

  /// The answer Gmail gives every sign-in, instead of the mail: offline,
  /// refused, and so on. [MailProblem.none] reads the mail.
  MailProblem problem = MailProblem.none;

  /// The emails, by UID.
  final Map<int, MailMessage> mail = {};

  /// Addresses with an app password kept on the phone.
  final Set<String> kept = {};

  final List<(String, int, int)> fetches = [];
  int connects = 0;
  int opened = 0;

  void receive(int uid, String text, DateTime at, {String sender = 'Bank Alerts', bool isShow = false}) => mail[uid] =
      MailMessage(uid: uid, sender: sender, text: text, receivedAt: at.millisecondsSinceEpoch, isShow: isShow);

  int get _next => mail.isEmpty ? 1 : mail.keys.reduce((a, b) => a > b ? a : b) + 1;

  @override
  Future<MailConnectResult> connect(String address, String appPassword) async {
    connects++;
    if (problem != MailProblem.none) return MailConnectResult(problem: problem);
    if (!accepted.contains(appPassword)) return MailConnectResult(problem: MailProblem.wrongPassword);
    kept.add(address);
    return MailConnectResult(problem: MailProblem.none, uidValidity: uidValidity, uidNext: _next);
  }

  @override
  Future<MailFetchResult> fetch(String address, int uidValidity, int lastUid) async {
    fetches.add((address, uidValidity, lastUid));
    if (!kept.contains(address)) {
      return MailFetchResult(problem: MailProblem.noPassword, uidValidity: uidValidity, lastUid: lastUid, messages: []);
    }
    if (problem != MailProblem.none) {
      return MailFetchResult(problem: problem, uidValidity: uidValidity, lastUid: lastUid, messages: []);
    }
    if (uidValidity != this.uidValidity) {
      return MailFetchResult(
        problem: MailProblem.none,
        uidValidity: this.uidValidity,
        lastUid: _next - 1,
        messages: [],
      );
    }
    final newer = [
      for (final MapEntry(key: uid, value: message) in mail.entries)
        if (uid > lastUid) message,
    ]..sort((a, b) => a.uid.compareTo(b.uid));
    return MailFetchResult(
      problem: MailProblem.none,
      uidValidity: uidValidity,
      lastUid: newer.isEmpty ? lastUid : newer.last.uid,
      messages: newer,
    );
  }

  @override
  Future<bool> hasPassword(String address) async => kept.contains(address);

  @override
  Future<void> forget(String address) async => kept.remove(address);

  @override
  Future<void> openAppPasswords() async => opened++;

  /// District's movies page; null while offline.
  String? movies;
  int moviePages = 0;

  @override
  Future<String?> moviePage() async {
    moviePages++;
    return movies;
  }

  /// The file id each picture downloads as; null while offline.
  String? picture;
  final pictures = <String>[];

  @override
  Future<String?> savePicture(String url) async {
    pictures.add(url);
    return picture;
  }
}
