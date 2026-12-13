import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/vault/vault_engine.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_category_form.dart';
import '../../../design_system/components/loopd_glyph.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/vault_providers.dart';

/// New Vault category or Edit category (mockup 10e, `CategorySheet.dc.html`
/// in its Vault mode): the same form as an expense category, with the
/// Vault's deep colours and white icons. The seven default names stay; a
/// category the owner added can be renamed, and deleted while it is empty
/// (owner, 11 Dec 2026). Returns the category's id once saved, or null.
Future<String?> showVaultCategorySheet(BuildContext context, {VaultCategory? editing}) => showLoopdSheet<String>(
  context: context,
  tall: true,
  builder: (_) => VaultCategorySheet(editing: editing),
);

class VaultCategorySheet extends ConsumerWidget {
  const VaultCategorySheet({this.editing, super.key});

  final VaultCategory? editing;

  static const deleteKey = ValueKey('vault-category-delete');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final editing = this.editing;
    final others = [
      for (final k in ref.watch(vaultCategoriesProvider).value ?? const <VaultCategory>[])
        if (k.id != editing?.id) k,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  editing == null ? 'New category' : 'Edit category',
                  style: LoopdType.title.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            LoopdRoundButton(
              icon: Icons.close_rounded,
              label: 'Close',
              background: c.surfaceRaised,
              foreground: c.textPrimary,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        const SizedBox(height: LoopdSpace.lg),
        Expanded(
          child: LoopdCategoryForm(
            palette: LoopdCategoryColours.vault,
            // Vault categories may share a colour or an icon: there are more
            // categories than colours.
            colours: [for (var i = 0; i < LoopdCategoryColours.vault.length; i++) i],
            icons: LoopdGlyph.vaultIcons,
            glyph: const Color(0xFFFFFFFF),
            subtitle: editing == null ? 'Vault category' : 'Vault category · ${_count(editing.documents)}',
            hint: 'e.g. Property',
            nameMax: VaultRules.categoryNameMax,
            name: editing?.name ?? '',
            // A new one starts on a colour and an icon no category uses yet.
            colour:
                editing?.colour ??
                [
                  for (var i = 0; i < LoopdCategoryColours.vault.length; i++)
                    if (others.every((k) => k.colour != i)) i,
                ].firstOrNull,
            icon:
                editing?.icon ??
                [
                  for (final (key, _) in LoopdGlyph.vaultIcons)
                    if (others.every((k) => k.icon != key)) key,
                ].firstOrNull,
            editing: editing != null,
            fixedName: editing?.builtIn ?? false,
            // Checked again on save; this only warns while typing.
            sameName: (name) => others.where((k) => k.name.toLowerCase() == name.toLowerCase()).firstOrNull?.name,
            onSave: (name, colour, icon) async {
              final vault = ref.read(vaultEngineProvider);
              try {
                final String id;
                if (editing == null) {
                  id = await vault.addCategory(name: name, colour: colour, icon: icon);
                } else {
                  id = editing.id;
                  await vault.updateCategory(id, name: editing.builtIn ? null : name, colour: colour, icon: icon);
                }
                if (context.mounted) Navigator.of(context).pop(id);
                return null;
              } on VaultException catch (error) {
                return switch (error.failure) {
                  VaultFailure.duplicateCategory => 'You already have a category called $name.',
                  VaultFailure.notFound => 'This category was deleted. Close this and try again.',
                  _ => 'Check the name: up to ${VaultRules.categoryNameMax} letters.',
                };
              }
            },
            footer: editing == null || editing.builtIn ? null : _DeleteButton(category: editing),
          ),
        ),
      ],
    );
  }

  static String _count(int n) => n == 1 ? '1 document' : '$n documents';
}

class _DeleteButton extends ConsumerWidget {
  const _DeleteButton({required this.category});

  final VaultCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empty = category.documents == 0;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LoopdSpace.md),
        LoopdButton(
          key: VaultCategorySheet.deleteKey,
          label: 'Delete category',
          style: LoopdButtonStyle.danger,
          icon: Icons.delete_outline_rounded,
          onTap: empty
              ? () async {
                  try {
                    await ref.read(vaultEngineProvider).deleteCategory(category.id);
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    showLoopdToast(context, 'Deleted ${category.name}', kind: LoopdToastKind.deleted);
                  } on VaultException {
                    if (context.mounted) {
                      showLoopdToast(context, 'Move or delete its documents first.', kind: LoopdToastKind.problem);
                    }
                  }
                }
              : null,
        ),
        if (!empty) ...[
          const SizedBox(height: LoopdSpace.sm),
          Text(
            'Move or delete its documents first, then it can be deleted.',
            textAlign: TextAlign.center,
            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
  }
}
