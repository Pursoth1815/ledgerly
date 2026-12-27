import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../database/app_database.dart';
import '../platform/shared_text.dart';
import 'settings_dao.dart';

part 'profile_answers_setting.g.dart';

final _log = Logger('profile.answers');

/// The owner's links and job answers, to copy into a form (Phase 12, part 2,
/// mockups 28 to 28e). Null for what is not filled in. They are kept only in
/// Loopd's encrypted database and its backups, and never logged; the two
/// links are also in the icon's menu, which Android keeps.
class ProfileAnswers {
  const ProfileAnswers({this.linkedIn, this.gitHub, this.email, this.phone, this.intro, this.resumeId});

  /// Always with https://.
  final String? linkedIn;
  final String? gitHub;
  final String? email;
  final String? phone;
  final String? intro;

  /// The Vault document that is the resume. It may be deleted since.
  final String? resumeId;

  bool get isEmpty => [linkedIn, gitHub, email, phone, intro, resumeId].every((answer) => answer == null);

  ProfileAnswers withLinks({String? linkedIn, String? gitHub}) =>
      ProfileAnswers(linkedIn: linkedIn, gitHub: gitHub, email: email, phone: phone, intro: intro, resumeId: resumeId);

  ProfileAnswers withResume(String? id) =>
      ProfileAnswers(linkedIn: linkedIn, gitHub: gitHub, email: email, phone: phone, intro: intro, resumeId: id);
}

class ProfileAnswersStore {
  ProfileAnswersStore(AppDatabase database) : _dao = SettingsDao(database);

  static const key = 'profile.answers';
  static const askedKey = 'profile.links_asked';

  final SettingsDao _dao;

  Future<ProfileAnswers> load() async {
    final saved = await _dao.read(key);
    if (saved == null) return const ProfileAnswers();
    final json = jsonDecode(saved) as Map<String, Object?>;
    String? read(String name) => json[name] as String?;
    return ProfileAnswers(
      linkedIn: read('linkedin'),
      gitHub: read('github'),
      email: read('email'),
      phone: read('phone'),
      intro: read('intro'),
      resumeId: read('resume'),
    );
  }

  Future<void> save(ProfileAnswers answers) => _dao.write(
    key,
    jsonEncode({
      'linkedin': ?answers.linkedIn,
      'github': ?answers.gitHub,
      'email': ?answers.email,
      'phone': ?answers.phone,
      'intro': ?answers.intro,
      'resume': ?answers.resumeId,
    }),
  );

  /// Whether the links were asked for (28d). They are asked for once.
  Future<bool> linksAsked() async => await _dao.read(askedKey) != null;

  Future<void> markLinksAsked() => _dao.write(askedKey, 'yes');
}

@Riverpod(keepAlive: true)
class ProfileAnswersSetting extends _$ProfileAnswersSetting {
  ProfileAnswersStore get _store => ProfileAnswersStore(ref.read(appDatabaseProvider));

  @override
  Future<ProfileAnswers> build() => _store.load();

  Future<void> save(ProfileAnswers answers) async {
    await _store.save(answers);
    state = AsyncData(answers);
    await syncIconMenu();
  }

  /// Makes the icon's menu say what is saved. Also run at each start, as a
  /// restore brings links without their menu.
  Future<void> syncIconMenu() async {
    final answers = await future;
    try {
      await ref.read(shareApiProvider).setCopyLinks(answers.linkedIn, answers.gitHub);
    } on PlatformException catch (error) {
      // The next start tries again.
      _log.warning('icon_menu_failed code=${error.code}');
    }
  }
}

/// [typed] as a whole link that starts with https://, or null when it is not
/// a link, such as only a user name.
String? tidyLink(String typed) {
  final bare = typed.trim().replaceFirst(RegExp('^https?://', caseSensitive: false), '');
  final link = Uri.tryParse('https://$bare');
  final whole = link != null && link.host.contains('.') && link.userInfo.isEmpty && !bare.contains(RegExp(r'\s'));
  return whole ? 'https://$bare' : null;
}
