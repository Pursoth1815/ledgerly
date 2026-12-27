import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../vault/vault.dart';
import 'profile_parts.dart';

/// Picks the resume from the Vault's documents (28e), once the Vault is
/// unlocked. Null when nothing was chosen; an id of null is no resume.
Future<({String? id})?> chooseResume(BuildContext context, {String? current}) async {
  ({String? id})? chosen;
  await withVaultOpen(context, () async {
    // Read before it opens, so the sheet has its height from the first frame.
    final container = ProviderScope.containerOf(context, listen: false);
    final documents = container.listen(vaultDocumentsProvider, (_, _) {});
    try {
      await container.read(vaultDocumentsProvider.future);
      if (!context.mounted) return;
      chosen = await showLoopdSheet<({String? id})>(
        context: context,
        builder: (_) => ChooseResumeSheet(current: current),
      );
    } finally {
      documents.close();
    }
  });
  return chosen;
}

class ChooseResumeSheet extends ConsumerWidget {
  const ChooseResumeSheet({this.current, super.key});

  final String? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // Locked again, such as after Loopd left the screen: the names go too.
    ref.listen(vaultOpenProvider, (_, open) {
      final route = ModalRoute.of(context);
      if (!open && route != null && route.isActive) Navigator.of(context).removeRoute(route);
    });
    final documents = ref.watch(vaultDocumentsProvider).value;
    final categories = {
      for (final k in ref.watch(vaultCategoriesProvider).value ?? const <VaultCategory>[]) k.id: k.name,
    };
    final today = ref.watch(vaultClockProvider)();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileHeader(title: 'Choose resume'),
        const SizedBox(height: LoopdSpace.lg),
        if (documents != null && documents.isEmpty)
          Text(
            'The Vault has no documents yet. Add your resume there first, then choose it here.',
            style: LoopdType.body.copyWith(color: c.textSecondary),
          ),
        if (documents != null && documents.isNotEmpty)
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(LoopdSpace.lg, 2, LoopdSpace.sm, 2),
              decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.card)),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: documents.length,
                separatorBuilder: (_, _) => Divider(height: 1, thickness: 1, color: c.line),
                itemBuilder: (context, i) {
                  final document = documents[i];
                  final on = document.id == current;
                  final about = [
                    ?categories[document.categoryId],
                    'added ${vaultDate(document.createdAt, today, year: true)}',
                  ].join(' · ');
                  return LoopdPressable(
                    label: '${document.name}, $about',
                    selected: on,
                    onTap: () => Navigator.of(context).pop((id: document.id)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Row(
                        children: [
                          Icon(Icons.description_outlined, size: 20, color: c.textSecondary),
                          const SizedBox(width: LoopdSpace.md),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(document.name, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                                  Text(
                                    about,
                                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (on) Icon(Icons.check_rounded, size: 20, color: c.money),
                          const SizedBox(width: LoopdSpace.sm),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        if (current != null) ...[
          const SizedBox(height: LoopdSpace.sm),
          Center(
            child: LoopdPressable(
              label: 'No resume in Profile',
              onTap: () => Navigator.of(context).pop((id: null)),
              child: Container(
                height: LoopdSize.minTouch,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                child: Text('No resume in Profile', style: LoopdType.label.copyWith(color: c.textSecondary)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
