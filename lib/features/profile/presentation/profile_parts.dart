import 'package:flutter/material.dart';

import '../../../core/settings/profile_answers_setting.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// The title of Edit profile or Choose resume, with Close.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
          ),
        ),
        Semantics(
          container: true,
          child: LoopdRoundButton(
            icon: Icons.close_rounded,
            label: 'Close',
            background: c.surfaceRaised,
            foreground: c.textPrimary,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

/// A labelled box to type in (28c and 28d).
class ProfileField extends StatelessWidget {
  const ProfileField({
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hint,
    this.keyboard = TextInputType.text,
    this.capitals = TextCapitalization.none,
    this.long = false,
    super.key,
  });

  const ProfileField.linkedIn(TextEditingController controller, {Key? key})
    : this(
        key: key,
        fieldKey: linkedInKey,
        label: 'LinkedIn',
        controller: controller,
        hint: 'linkedin.com/in/yourname',
        keyboard: TextInputType.url,
      );

  const ProfileField.gitHub(TextEditingController controller, {Key? key})
    : this(
        key: key,
        fieldKey: gitHubKey,
        label: 'GitHub',
        controller: controller,
        hint: 'github.com/yourname',
        keyboard: TextInputType.url,
      );

  static const linkedInKey = ValueKey('profile-linkedin');
  static const gitHubKey = ValueKey('profile-github');

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hint;
  final TextInputType keyboard;
  final TextCapitalization capitals;

  /// Grows with what is typed.
  final bool long;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.inner),
      ),
      child: TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: long ? TextInputType.multiline : keyboard,
        textCapitalization: capitals,
        // Links, an email and a phone number are not words to correct.
        autocorrect: capitals != TextCapitalization.none,
        minLines: long ? 3 : 1,
        maxLines: long ? 8 : 1,
        textInputAction: long ? TextInputAction.newline : TextInputAction.next,
        style: LoopdType.body.copyWith(color: c.textPrimary),
        cursorColor: c.vault,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          floatingLabelStyle: WidgetStateTextStyle.resolveWith(
            (states) => LoopdType.body.copyWith(color: states.contains(WidgetState.focused) ? c.vault : c.textMuted),
          ),
          hintText: hint,
          hintStyle: LoopdType.body.copyWith(color: c.textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 9, LoopdSpace.lg, 10),
        ),
      ),
    );
  }
}

/// What to say when what was typed is not a whole link; null when it is, or
/// is left empty.
String? linkProblem({required String linkedIn, required String gitHub}) {
  bool wrong(String typed) => typed.trim().isNotEmpty && tidyLink(typed) == null;
  if (wrong(linkedIn)) return 'Paste the whole LinkedIn link, such as linkedin.com/in/yourname.';
  if (wrong(gitHub)) return 'Paste the whole GitHub link, such as github.com/yourname.';
  return null;
}
