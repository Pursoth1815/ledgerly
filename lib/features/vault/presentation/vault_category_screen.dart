import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_paths.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_category_form.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'document_sheet.dart';
import 'providers/vault_providers.dart';
import 'vault_category_sheet.dart';
import 'vault_parts.dart';

/// One Vault category's documents (mockup V3, `VaultCategory.dc.html`).
/// Edit opens the category sheet (10e); "Add to Identity" adds a document
/// already in this category.
class VaultCategoryScreen extends StatelessWidget {
  const VaultCategoryScreen({required this.categoryId, super.key});

  final String categoryId;

  static const editKey = ValueKey('vault-category-edit');
  static const addKey = ValueKey('vault-category-add');

  @override
  Widget build(BuildContext context) => VaultGate(child: _Body(categoryId: categoryId));
}

class _Body extends ConsumerWidget {
  const _Body({required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final categoriesAsync = ref.watch(vaultCategoriesProvider);
    final documentsAsync = ref.watch(vaultDocumentsProvider);
    final category = categoriesAsync.value?.where((k) => k.id == categoryId).firstOrNull;
    final documents = [
      for (final d in documentsAsync.value ?? const <VaultDocument>[])
        if (d.categoryId == categoryId) d,
    ];
    final today = ref.watch(vaultClockProvider)();
    final loaded = categoriesAsync.hasValue && documentsAsync.hasValue;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 120),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const VaultBackButton(label: 'Back to the Vault'),
                if (category != null)
                  VaultHeaderButton(
                    key: VaultCategoryScreen.editKey,
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    onTap: () => showVaultCategorySheet(context, editing: category),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (categoriesAsync.hasError || documentsAsync.hasError)
              const LoopdErrorNote('This category could not be loaded. Go back and open it again.')
            else if (category == null && loaded)
              Text('This category was deleted.', style: LoopdType.body.copyWith(color: c.textSecondary))
            else if (category != null) ...[
              Row(
                children: [
                  LoopdCategoryTile(
                    color: vaultColour(category.colour),
                    glyph: const Color(0xFFFFFFFF),
                    icon: category.icon,
                    size: 56,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(category.name, style: LoopdType.pageTitle.copyWith(color: c.textPrimary)),
                        ),
                        Text(switch (documents.length) {
                          0 => 'No documents yet',
                          1 => '1 document',
                          final n => '$n documents',
                        }, style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LoopdSpace.xl),
              if (documents.isNotEmpty) ...[
                VaultListCard(
                  children: [
                    for (final (i, d) in documents.indexed)
                      DocumentListRow(
                        document: d,
                        colour: category.colour,
                        today: today,
                        onDelete: () => deleteVaultDocument(context, ref, d),
                        divider: i < documents.length - 1,
                        onTap: () => context.go(RoutePaths.vaultDocument(d.id, categoryId: categoryId)),
                      ),
                  ],
                ),
                const SizedBox(height: LoopdSpace.xl),
              ],
              LoopdDashedButton(
                key: VaultCategoryScreen.addKey,
                label: 'Add to ${category.name}',
                color: c.vault,
                height: 56,
                radius: LoopdRadius.card,
                onTap: () => showAddDocumentSheet(context, categoryId: category.id),
              ),
              const SizedBox(height: LoopdSpace.xl),
              Text(
                'Tap a document to open it, or swipe it left to delete it. An expiry date gives one reminder, 14 days before, at 9:00 am.',
                style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
