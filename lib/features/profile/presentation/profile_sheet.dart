import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/settings/profile_photo_setting.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'name_form.dart';
import 'profile_avatar.dart';

/// Profile, from More (owner, 12 Dec 2026): a round picture at the top, which
/// can be added, changed or removed, the name below it, and Save. The first
/// open still asks only for the name. What waits in the Review Inbox is
/// checked against a new name at once.
Future<void> showProfileSheet(BuildContext context) =>
    showLoopdSheet<void>(context: context, title: 'Profile', builder: (_) => const ProfileSheet());

/// What to do with the picture.
enum _PhotoChoice { camera, file, remove }

class ProfileSheet extends ConsumerStatefulWidget {
  const ProfileSheet({super.key});

  static const photoKey = ValueKey('profile-photo');

  @override
  ConsumerState<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<ProfileSheet> {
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

  /// Saved with the name, by Save.
  Future<void> _savePhoto() async {
    final photos = ref.read(profilePhotoProvider.notifier);
    if (_removed) {
      await photos.save(null);
    } else if (_picked case final picked?) {
      await photos.save(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = _shown;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Semantics(
            container: true,
            child: LoopdPressable(
              key: ProfileSheet.photoKey,
              label: shown == null ? 'Add a profile picture' : 'Change the profile picture',
              onTap: _change,
              child: Stack(
                children: [
                  ProfileAvatar(photo: shown),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.vaultSolid,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: 3),
                      ),
                      child: Icon(
                        shown == null ? Icons.add_a_photo_outlined : Icons.edit_outlined,
                        size: 15,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          shown == null ? 'Add a picture, if you like' : 'Tap the picture to change it',
          textAlign: TextAlign.center,
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.xl),
        NameForm(buttonLabel: 'Save', beforeSaved: _savePhoto, onSaved: () => Navigator.of(context).pop()),
      ],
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
