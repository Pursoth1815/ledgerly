import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/settings/profile_answers_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'profile_parts.dart';

final _log = Logger('profile.links');

/// Asks for the two links in the icon's menu (28d). `app/` shows it once.
Future<void> showAddLinksSheet(BuildContext context) =>
    showLoopdSheet<void>(context: context, title: 'Add your links?', builder: (_) => const AddLinksSheet());

class AddLinksSheet extends ConsumerStatefulWidget {
  const AddLinksSheet({super.key});

  @override
  ConsumerState<AddLinksSheet> createState() => _AddLinksSheetState();
}

class _AddLinksSheetState extends ConsumerState<AddLinksSheet> {
  final _linkedIn = TextEditingController();
  final _gitHub = TextEditingController();
  bool _saving = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    for (final field in [_linkedIn, _gitHub]) {
      field.addListener(() => setState(() => _problem = null));
    }
  }

  @override
  void dispose() {
    _linkedIn.dispose();
    _gitHub.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = linkProblem(linkedIn: _linkedIn.text, gitHub: _gitHub.text);
    if (problem != null) return setState(() => _problem = problem);
    setState(() => _saving = true);
    try {
      final answers = await ref.read(profileAnswersSettingProvider.future);
      await ref
          .read(profileAnswersSettingProvider.notifier)
          .save(answers.withLinks(linkedIn: tidyLink(_linkedIn.text), gitHub: tidyLink(_gitHub.text)));
    } on Exception catch (error) {
      _log.warning('links_save_failed ${error.runtimeType}');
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
    final typed = _linkedIn.text.trim().isNotEmpty || _gitHub.text.trim().isNotEmpty;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Then hold the Loopd icon to copy one, without opening Loopd. You can add or change them later in Profile.',
            style: LoopdType.label.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
          ),
          const SizedBox(height: LoopdSpace.lg),
          ProfileField.linkedIn(_linkedIn),
          ProfileField.gitHub(_gitHub),
          if (_problem case final problem?) LoopdErrorNote(problem),
          const SizedBox(height: LoopdSpace.lg),
          LoopdButton(label: 'Save', onTap: typed && !_saving ? _save : null),
          Semantics(
            container: true,
            child: LoopdPressable(
              label: 'Skip',
              onTap: () => Navigator.of(context).pop(),
              child: SizedBox(
                height: LoopdSize.button,
                child: Center(
                  child: Text('Skip', style: LoopdType.bodyStrong.copyWith(color: c.textSecondary)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
