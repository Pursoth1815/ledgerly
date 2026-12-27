import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/capture_inbox/own_name.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/settings/profile_answers_setting.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../core/settings/profile_photo_setting.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../vault/vault.dart';
import 'choose_resume_sheet.dart';
import 'name_form.dart';
import 'profile_avatar.dart';
import 'profile_parts.dart';

final _log = Logger('profile.edit');

/// Edit profile (28c): the round picture, which can be added, changed or
/// removed (owner, 12 Dec 2026), the name, and the links, job answers and
/// resume of Phase 12, part 2. All but the name are optional. What waits in
/// the Review Inbox is checked against a new name at once.
Future<void> showProfileEditSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final answers = await container.read(profileAnswersSettingProvider.future);
  if (!context.mounted) return;
  await showLoopdSheet<void>(
    context: context,
    builder: (_) => ProfileEditSheet(answers: answers),
  );
}

/// What to do with the picture.
enum _PhotoChoice { camera, file, remove }

class ProfileEditSheet extends ConsumerStatefulWidget {
  const ProfileEditSheet({required this.answers, super.key});

  final ProfileAnswers answers;

  static const photoKey = ValueKey('profile-photo');
  static const emailKey = ValueKey('profile-email');
  static const phoneKey = ValueKey('profile-phone');
  static const introKey = ValueKey('profile-intro');

  @override
  ConsumerState<ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends ConsumerState<ProfileEditSheet> {
  late final _name = TextEditingController(text: ref.read(profileNameProvider));
  late final _linkedIn = TextEditingController(text: widget.answers.linkedIn);
  late final _gitHub = TextEditingController(text: widget.answers.gitHub);
  late final _email = TextEditingController(text: widget.answers.email);
  late final _phone = TextEditingController(text: widget.answers.phone);
  late final _intro = TextEditingController(text: widget.answers.intro);
  late final _fields = [_name, _linkedIn, _gitHub, _email, _phone, _intro];
  late String? _resumeId = widget.answers.resumeId;
  bool _saving = false;
  String? _problem;

  /// The picture picked in this sheet, not saved yet.
  VaultFile? _picked;
  bool _removed = false;

  VaultFile? get _shown => _removed ? null : (_picked ?? ref.watch(profilePhotoProvider).value);

  Future<void> _change() async {
    final has = _shown != null;
    final choice = await showLoopdSheet<_PhotoChoice>(
      context: context,
      title: 'Profile picture',
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChoiceRow(icon: Icons.photo_camera_outlined, label: 'Take a photo', value: _PhotoChoice.camera),
          _ChoiceRow(icon: Icons.photo_library_outlined, label: 'Choose a photo', value: _PhotoChoice.file),
          if (has) _ChoiceRow(icon: Icons.delete_outline_rounded, label: 'Remove picture', value: _PhotoChoice.remove),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == _PhotoChoice.remove) {
      setState(() {
        _picked = null;
        _removed = true;
      });
      return;
    }
    final files = ref.read(vaultFilesProvider);
    try {
      final file = choice == _PhotoChoice.camera ? await files.takePhoto() : (await files.pick())?.file;
      if (file == null || !mounted) return;
      if (file.kind != VaultFileKind.image) {
        showLoopdToast(context, 'Choose a photo, not a PDF', kind: LoopdToastKind.problem);
        return;
      }
      setState(() {
        _picked = file;
        _removed = false;
      });
    } on FileException {
      if (mounted) {
        showLoopdToast(context, 'That photo could not be added. Try another one.', kind: LoopdToastKind.problem);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    for (final field in _fields) {
      field.addListener(() => setState(() => _problem = null));
    }
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseResume(VaultDocument? current) async {
    FocusScope.of(context).unfocus();
    final chosen = await chooseResume(context, current: current?.id);
    if (chosen != null && mounted) setState(() => _resumeId = chosen.id);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final problem = linkProblem(linkedIn: _linkedIn.text, gitHub: _gitHub.text);
    if (problem != null) return setState(() => _problem = problem);
    setState(() => _saving = true);
    // Exactly what was typed, without the spaces around it.
    String? typed(TextEditingController field) => switch (field.text.trim()) {
      '' => null,
      final text => text,
    };
    try {
      await ref.read(profileNameProvider.notifier).save(_name.text);
      final photos = ref.read(profilePhotoProvider.notifier);
      if (_removed) {
        await photos.save(null);
      } else if (_picked case final picked?) {
        await photos.save(picked);
      }
      await ref
          .read(profileAnswersSettingProvider.notifier)
          .save(
            ProfileAnswers(
              linkedIn: tidyLink(_linkedIn.text),
              gitHub: tidyLink(_gitHub.text),
              email: typed(_email),
              phone: typed(_phone),
              intro: typed(_intro),
              resumeId: _resumeId,
            ),
          );
    } on Exception catch (error) {
      _log.warning('save_failed ${error.runtimeType}');
      if (mounted) {
        setState(() {
          _saving = false;
          _problem = 'This could not be saved. Try again.';
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = _shown;
    final usable = isUsableName(_name.text);
    final problem =
        _problem ??
        (_name.text.trim().length > 1 && !usable ? 'Use English letters in your name, as in your bank SMS.' : null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileHeader(title: 'Edit profile'),
        const SizedBox(height: LoopdSpace.lg),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Semantics(
                    container: true,
                    child: LoopdPressable(
                      key: ProfileEditSheet.photoKey,
                      label: shown == null ? 'Add a profile picture' : 'Change the profile picture',
                      onTap: _change,
                      child: Stack(
                        children: [
                          ProfileAvatar(photo: shown, size: 88),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: c.vaultSolid,
                                shape: BoxShape.circle,
                                border: Border.all(color: c.surface, width: 3),
                              ),
                              child: Icon(
                                shown == null ? Icons.add_a_photo_outlined : Icons.edit_outlined,
                                size: 14,
                                color: const Color(0xFFFFFFFF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LoopdSpace.lg),
                ProfileField(
                  fieldKey: NameForm.fieldKey,
                  label: 'Name',
                  controller: _name,
                  hint: 'Your real name',
                  keyboard: TextInputType.name,
                  capitals: TextCapitalization.words,
                ),
                ProfileField.linkedIn(_linkedIn),
                ProfileField.gitHub(_gitHub),
                ProfileField(
                  fieldKey: ProfileEditSheet.emailKey,
                  label: 'Email',
                  controller: _email,
                  keyboard: TextInputType.emailAddress,
                ),
                ProfileField(
                  fieldKey: ProfileEditSheet.phoneKey,
                  label: 'Phone',
                  controller: _phone,
                  keyboard: TextInputType.phone,
                ),
                ProfileField(
                  fieldKey: ProfileEditSheet.introKey,
                  label: 'Short intro',
                  controller: _intro,
                  capitals: TextCapitalization.sentences,
                  long: true,
                ),
                _resume(c),
              ],
            ),
          ),
        ),
        if (problem != null) ...[const SizedBox(height: LoopdSpace.md), LoopdErrorNote(problem)],
        const SizedBox(height: LoopdSpace.lg),
        LoopdButton(label: 'Save', onTap: usable && !_saving ? _save : null),
      ],
    );
  }

  /// The resume from the Vault, with Choose, or Change once there is one.
  Widget _resume(LoopdColors c) {
    final id = _resumeId;
    // Null too when the document was deleted from the Vault.
    final document = id == null ? null : ref.watch(vaultDocumentProvider(id)).value;
    final name = document?.name ?? 'None';
    final action = document == null ? 'Choose' : 'Change';
    return Semantics(
      container: true,
      child: LoopdPressable(
        label: 'Resume, from the Vault: $name. $action',
        onTap: () => _chooseResume(document),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 9),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resume, from the Vault',
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(name, style: LoopdType.body.copyWith(color: document == null ? c.textMuted : c.textPrimary)),
                  ],
                ),
              ),
              const SizedBox(width: LoopdSpace.md),
              Text(action, style: LoopdType.label.copyWith(color: c.textSecondary)),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final _PhotoChoice value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final danger = value == _PhotoChoice.remove;
    return Semantics(
      container: true,
      child: LoopdPressable(
        label: label,
        onTap: () => Navigator.of(context).pop(value),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Icon(icon, size: 22, color: danger ? c.danger : c.textPrimary),
              const SizedBox(width: LoopdSpace.md),
              Text(label, style: LoopdType.bodyStrong.copyWith(color: danger ? c.danger : c.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}
