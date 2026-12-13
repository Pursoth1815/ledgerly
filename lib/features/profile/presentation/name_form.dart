import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/capture_inbox/own_name.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

final _log = Logger('profile.name');

/// The name field, the note about using a real name, and the button. The
/// first open and More use the same one.
class NameForm extends ConsumerStatefulWidget {
  const NameForm({required this.buttonLabel, this.onSaved, this.beforeSaved, super.key});

  final String buttonLabel;
  final VoidCallback? onSaved;

  /// Saves what else the form's sheet holds, such as the profile picture,
  /// once the name is saved.
  final Future<void> Function()? beforeSaved;

  static const fieldKey = ValueKey('profile-name');
  static const maxLength = 60;

  @override
  ConsumerState<NameForm> createState() => _NameFormState();
}

class _NameFormState extends ConsumerState<NameForm> {
  late final _name = TextEditingController(text: ref.read(profileNameProvider) ?? '');
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _failed = false));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref.read(profileNameProvider.notifier).save(_name.text);
      await widget.beforeSaved?.call();
    } on Exception catch (error) {
      _log.warning('name_save_failed ${error.runtimeType}');
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final usable = isUsableName(_name.text);
    final wrong = _name.text.trim().length > 1 && !usable;
    OutlineInputBorder border(Color colour) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LoopdRadius.inner),
      borderSide: BorderSide(color: colour, width: 1.5),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: NameForm.fieldKey,
          controller: _name,
          textCapitalization: TextCapitalization.words,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(NameForm.maxLength)],
          onSubmitted: (_) {
            if (usable && !_saving) _save();
          },
          style: LoopdType.heading.copyWith(color: c.textPrimary),
          cursorColor: c.vault,
          decoration: InputDecoration(
            hintText: 'Your real name',
            hintStyle: LoopdType.heading.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
            filled: true,
            fillColor: c.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.lg),
            enabledBorder: border(c.line),
            focusedBorder: border(c.vault),
          ),
        ),
        const SizedBox(height: LoopdSpace.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
          decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: c.vault),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Use your real name, as your bank writes it in SMS. Not a nickname, and not only a surname. Loopd '
                  'uses it to spot money you send to yourself, and always asks you first. It stays on this phone.',
                  style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
                ),
              ),
            ],
          ),
        ),
        if (wrong || _failed) ...[
          const SizedBox(height: LoopdSpace.md),
          LoopdErrorNote(_failed ? 'This could not be saved. Try again.' : 'Use English letters, as in your bank SMS.'),
        ],
        const SizedBox(height: LoopdSpace.lg),
        LoopdButton(label: widget.buttonLabel, onTap: usable && !_saving ? _save : null),
      ],
    );
  }
}
