import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';

import '../../../core/platform/shared_text.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/settings/profile_answers_setting.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../core/settings/profile_photo_setting.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../vault/vault.dart';
import 'choose_resume_sheet.dart';
import 'copy_button.dart';
import 'profile_cover.dart';
import 'profile_edit_sheet.dart';

final _log = Logger('features.profile');

/// Profile, from the picture on Today and from More (Phase 12, part 2, 28):
/// the links and job answers to copy, and the resume. While nothing is
/// filled in, it opens Edit instead.
Future<void> showProfileSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final answers = await container.read(profileAnswersSettingProvider.future);
  if (!context.mounted) return;
  if (answers.isEmpty) return showProfileEditSheet(context);
  // Loopd's own sheet, but its cover goes to the edges.
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: context.colors.surface,
    barrierColor: context.colors.scrim,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(LoopdRadius.sheet))),
    builder: (_) => const ProfileSheet(),
  );
}

class ProfileSheet extends ConsumerStatefulWidget {
  const ProfileSheet({super.key});

  @override
  ConsumerState<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<ProfileSheet> {
  /// The answer just copied: its button is a tick for a moment.
  String? _copied;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _copy(String label, String value, {required bool private}) async {
    try {
      await ref.read(shareApiProvider).copyText(value, private);
    } on PlatformException catch (error, stack) {
      _log.warning('copy_failed', error, stack);
      if (mounted) showLoopdToast(context, 'Could not copy. Try again.', kind: LoopdToastKind.problem);
      return;
    }
    if (!mounted) return;
    HapticFeedback.lightImpact().ignore();
    _tick?.cancel();
    _tick = Timer(const Duration(milliseconds: 1600), () => setState(() => _copied = null));
    setState(() => _copied = label);
  }

  Future<void> _edit() async {
    await showProfileEditSheet(context);
    // Everything was cleared: there is nothing left to copy.
    if (mounted && (ref.read(profileAnswersSettingProvider).value?.isEmpty ?? false)) Navigator.of(context).pop();
  }

  Future<void> _chooseResume() async {
    final chosen = await chooseResume(context);
    if (chosen == null || !mounted) return;
    final answers = await ref.read(profileAnswersSettingProvider.future);
    await ref.read(profileAnswersSettingProvider.notifier).save(answers.withResume(chosen.id));
  }

  /// The document's own page, where the Vault lock asks.
  void _openResume(VaultDocument document) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(RoutePaths.vaultDocument(document.id, categoryId: document.categoryId));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final answers = ref.watch(profileAnswersSettingProvider).value ?? const ProfileAnswers();
    final name = ref.watch(profileNameProvider) ?? '';
    // As tall as what is filled in; it scrolls once that is over the screen.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCover(photo: ref.watch(profilePhotoProvider).value, onEdit: _edit),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 10, LoopdSpace.gutter, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    name,
                    semanticsLabel: 'Profile, $name',
                    textAlign: TextAlign.center,
                    style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 26, height: 1.2),
                  ),
                ),
                ..._group(c, 'Links', [
                  if (answers.linkedIn case final link?) _answer(c, 'LinkedIn', link, link: true),
                  if (answers.gitHub case final link?) _answer(c, 'GitHub', link, link: true),
                ]),
                ..._group(c, 'Job answers', [
                  if (answers.email case final email?) _answer(c, 'Email', email),
                  if (answers.phone case final phone?) _answer(c, 'Phone', phone),
                  if (answers.intro case final intro?) _answer(c, 'Short intro', intro, lines: 2),
                ]),
                ..._group(c, 'Resume', [if (answers.resumeId case final id?) _resume(c, id)]),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _group(LoopdColors c, String name, List<Widget> rows) => [
    if (rows.isNotEmpty) ...[
      const SizedBox(height: LoopdSpace.lg),
      Semantics(
        header: true,
        child: Text(name, style: LoopdType.caption.copyWith(color: c.textMuted)),
      ),
      const SizedBox(height: LoopdSpace.sm),
      Container(
        padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 2, LoopdSpace.sm, 2),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, color: c.line), row],
          ],
        ),
      ),
    ],
  ];

  Widget _answer(LoopdColors c, String label, String value, {bool link = false, int lines = 1}) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: _TwoLines(
              top: label,
              // The whole link is copied; https:// is only left out here.
              bottom: link ? value.replaceFirst('https://', '') : value,
              lines: lines,
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          CopyButton(
            answer: label,
            copied: _copied == label,
            onTap: () => _copy(label, value, private: !link),
          ),
        ],
      ),
    );
  }

  Widget _resume(LoopdColors c, String id) {
    final reading = ref.watch(vaultDocumentProvider(id));
    if (!reading.hasValue) return const SizedBox(height: 64);
    final document = reading.value;
    if (document == null) {
      return LoopdPressable(
        label: 'Choose resume',
        onTap: _chooseResume,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              Expanded(
                child: Text('Choose resume', style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
              const SizedBox(width: LoopdSpace.sm),
            ],
          ),
        ),
      );
    }
    final added = vaultDate(document.createdAt, ref.watch(vaultClockProvider)(), year: true);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              child: LoopdPressable(
                label: 'Open ${document.name}, added $added',
                onTap: () => _openResume(document),
                child: _TwoLines(top: document.name, bottom: 'Added $added', nameFirst: true),
              ),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Semantics(
            container: true,
            child: LoopdPressable(
              label: 'Share resume',
              // No unlock: only the resume leaves, and it is shown nowhere
              // here (owner, 31 Dec 2026).
              onTap: () => shareVaultDocument(context, ref, document),
              child: Container(
                height: LoopdSize.minTouch,
                constraints: const BoxConstraints(minWidth: 72),
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(LoopdRadius.pill)),
                child: Center(
                  widthFactor: 1,
                  child: Text('Share', style: LoopdType.label.copyWith(color: c.textPrimary)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row's small label over its answer, or a document's name over its date.
class _TwoLines extends StatelessWidget {
  const _TwoLines({required this.top, required this.bottom, this.nameFirst = false, this.lines = 1});

  final String top;
  final String bottom;
  final bool nameFirst;

  /// How many lines of the answer show.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strong = LoopdType.bodyStrong.copyWith(color: c.textPrimary);
    final small = LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(top, maxLines: 2, overflow: TextOverflow.ellipsis, style: nameFirst ? strong : small),
          const SizedBox(height: 2),
          Text(bottom, maxLines: lines, overflow: TextOverflow.ellipsis, style: nameFirst ? small : strong),
        ],
      ),
    );
  }
}
