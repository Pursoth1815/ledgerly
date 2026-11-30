import 'package:loopd/core/platform/platform_api.g.dart';

/// The notification bridge without a phone: remembers what is showing.
class FakeNoticeApi extends NoticeApi {
  /// What is showing now, by id.
  final Map<String, PaymentNotice> showing = {};

  /// Every one shown with a sound, in order; silent updates are left out.
  final List<PaymentNotice> announced = [];

  /// How many times Android's question came up, and its answer; null for a
  /// question that was interrupted.
  int asked = 0;
  bool? answer = true;

  /// Already answered or explained, unless a test says otherwise.
  bool granted = true;
  bool permissionAnswered = true;

  /// Allow was tapped on Loopd's own question.
  bool allowedHere = false;
  bool explained = true;
  int settingsOpened = 0;

  /// Runs while Android's question is up.
  void Function()? whileAsking;
  String? opened;

  /// The owner swipes one away.
  void swipe(String id) => showing.remove(id);

  /// A phone where nothing is set up yet.
  void fresh() => granted = permissionAnswered = explained = false;

  @override
  Future<NoticeSetup> nextSetup() async {
    if (!granted) return permissionAnswered ? NoticeSetup.none : NoticeSetup.permission;
    return allowedHere && !explained ? NoticeSetup.lockScreen : NoticeSetup.none;
  }

  @override
  Future<void> askPermission() async {
    asked++;
    whileAsking?.call();
    final given = answer;
    if (given == null) return;
    permissionAnswered = true;
    granted = allowedHere = given;
  }

  @override
  Future<void> lockScreenExplained() async => explained = true;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<List<ShownNotice>> shown() async => [
    for (final notice in showing.values) ShownNotice(id: notice.id, version: notice.version),
  ];

  @override
  Future<void> show(List<PaymentNotice> notices, bool onlyIfShown) async {
    for (final notice in notices) {
      if (onlyIfShown && !showing.containsKey(notice.id)) continue;
      if (!showing.containsKey(notice.id)) announced.add(notice);
      showing[notice.id] = notice;
    }
  }

  @override
  Future<void> cancel(List<String> ids) async => ids.forEach(showing.remove);

  @override
  Future<String?> takeOpened() async {
    final target = opened;
    opened = null;
    return target;
  }
}
