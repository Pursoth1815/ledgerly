import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_paths.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_category_form.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_page_header.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'document_sheet.dart';
import 'providers/vault_providers.dart';
import 'vault_category_sheet.dart';
import 'vault_parts.dart';

/// The Document Vault (mockup 10b, `Vault.dc.html`): the categories, what
/// expires soon, and the latest documents. Before it opens it asks for the
/// fingerprint, face or PIN (V1); with no documents yet it offers Choose a
/// file and Take a photo (V2). Documents are added from a category, from the
/// empty Vault, or by sharing a file into Loopd; the header has no Add
/// button (owner, 11 Dec 2026).
class VaultScreen extends StatelessWidget {
  const VaultScreen({super.key});

  static const newCategoryKey = ValueKey('vault-new-category-tile');
  static const chooseFileKey = ValueKey('vault-empty-choose-file');
  static const takePhotoKey = ValueKey('vault-empty-take-photo');

  @override
  Widget build(BuildContext context) => const VaultGate(child: _VaultBody());
}

class _VaultBody extends ConsumerWidget {
  const _VaultBody();

  /// How many of the newest documents show under Recent.
  static const _recent = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final categoriesAsync = ref.watch(vaultCategoriesProvider);
    final documentsAsync = ref.watch(vaultDocumentsProvider);
    final categories = categoriesAsync.value;
    final documents = documentsAsync.value;
    final failed = categoriesAsync.hasError || documentsAsync.hasError;
    final today = ref.watch(vaultClockProvider)();
    final byId = {for (final k in categories ?? const <VaultCategory>[]) k.id: k};
    final soon = [
      for (final d in documents ?? const <VaultDocument>[])
        if (d.expiringSoon(today)) d,
    ]..sort((a, b) => a.expiresOn!.compareTo(b.expiresOn!));
    final subtitle = switch (documents?.length) {
      null || 0 => 'Encrypted on this phone',
      1 => '1 document, encrypted on this phone',
      final n => '$n documents, encrypted on this phone',
    };
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(text, style: LoopdType.small.copyWith(color: c.textMuted)),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 120),
          children: [
            // Back and the title on one line (owner, 12 Dec 2026).
            const LoopdPageHeader(title: 'Vault', backLabel: 'Back to More'),
            const SizedBox(height: LoopdSpace.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: LoopdSpace.xl),
            if (failed)
              const LoopdErrorNote('The Vault could not be loaded. Go back and open it again.')
            else if (categories == null || documents == null)
              const LoopdShimmer(
                label: 'Loading the Vault',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: LoopdSkeleton.card(height: 76, radius: LoopdRadius.card)),
                        SizedBox(width: 10),
                        Expanded(child: LoopdSkeleton.card(height: 76, radius: LoopdRadius.card)),
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: LoopdSkeleton.card(height: 76, radius: LoopdRadius.card)),
                        SizedBox(width: 10),
                        Expanded(child: LoopdSkeleton.card(height: 76, radius: LoopdRadius.card)),
                      ],
                    ),
                    SizedBox(height: LoopdSpace.xl),
                    LoopdSkeletonRows(),
                  ],
                ),
              )
            else ...[
              _CategoryGrid(
                categories: categories,
                onOpen: (k) => context.go(RoutePaths.vaultCategory(k.id)),
                onNew: () async {
                  final id = await showVaultCategorySheet(context);
                  if (id != null && context.mounted) context.go(RoutePaths.vaultCategory(id));
                },
              ),
              if (documents.isEmpty) ...[
                const SizedBox(height: LoopdSpace.xl),
                const _EmptyCard(),
              ] else ...[
                if (soon.isNotEmpty) ...[
                  const SizedBox(height: LoopdSpace.xl),
                  heading('Expiring soon'),
                  const SizedBox(height: 10),
                  for (final d in soon) ...[
                    _SoonRow(document: d, today: today, onTap: () => context.go(RoutePaths.vaultDocument(d.id))),
                    const SizedBox(height: LoopdSpace.sm),
                  ],
                ],
                const SizedBox(height: LoopdSpace.md),
                heading('Recent'),
                const SizedBox(height: 10),
                VaultListCard(
                  children: [
                    for (final (i, d) in documents.take(_recent).indexed)
                      DocumentListRow(
                        key: ValueKey(d.id),
                        document: d,
                        colour: byId[d.categoryId]?.colour ?? 0,
                        category: byId[d.categoryId]?.name,
                        today: today,
                        onDelete: () => deleteVaultDocument(context, ref, d),
                        divider: i < documents.take(_recent).length - 1,
                        onTap: () => context.go(RoutePaths.vaultDocument(d.id)),
                      ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// The categories, two to a row, then New category.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories, required this.onOpen, required this.onNew});

  final List<VaultCategory> categories;
  final void Function(VaultCategory category) onOpen;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A tile is as tall as its text, which grows with the phone's text size.
    final height = MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1).scale(76);
    String count(VaultCategory k) => switch (k.documents) {
      0 => 'None yet',
      1 => '1 document',
      final n => '$n documents',
    };
    final tiles = <Widget>[
      for (final k in categories)
        LoopdPressable(
          key: ValueKey('vault-category-tile-${k.id}'),
          onTap: () => onOpen(k),
          label: '${k.name}, ${count(k)}',
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(LoopdRadius.card),
            ),
            child: Row(
              children: [
                LoopdCategoryTile(color: vaultColour(k.colour), glyph: const Color(0xFFFFFFFF), icon: k.icon, size: 40),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        k.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Grows less, so "Insurance" still fits.
                        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                        style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                      ),
                      Text(
                        count(k),
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      LoopdPressable(
        key: VaultScreen.newCategoryKey,
        onTap: onNew,
        label: 'New category',
        child: CustomPaint(
          painter: LoopdDashedBorder(c.vault, LoopdRadius.card),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(13)),
                  child: Icon(Icons.add_rounded, size: 20, color: c.vault),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  // Shrinks a little rather than being cut on a narrow phone.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'New category',
                      maxLines: 1,
                      style: LoopdType.bodyStrong.copyWith(color: c.vault, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox.shrink()),
            ],
          ),
        ],
      ],
    );
  }
}

/// A document expiring within 30 days, on amber (10b).
class _SoonRow extends StatelessWidget {
  const _SoonRow({required this.document, required this.today, required this.onTap});

  final VaultDocument document;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final expires = document.expiresOn!;
    final days = document.daysLeft(today)!;
    final remind = DateTime(expires.year, expires.month, expires.day - VaultRules.remindDaysBefore);
    final day = DateTime(today.year, today.month, today.day);
    final when = days < 0
        ? 'Expired ${vaultDate(expires, today)}'
        : remind.isAfter(day)
        ? 'Expires ${vaultDate(expires, today)} · reminder on ${vaultDate(remind, today)}'
        : 'Expires ${vaultDate(expires, today)}';
    return LoopdPressable(
      onTap: onTap,
      label: '${document.name}, $when',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
        decoration: BoxDecoration(
          color: days < 0 ? c.dangerTint : c.lendingTint,
          borderRadius: BorderRadius.circular(LoopdRadius.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(document.name, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    when,
                    style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            ?expiryChip(context, document, today),
          ],
        ),
      ),
    );
  }
}

/// V2: no documents yet.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const white = Color(0xFFFFFFFF);
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.xl),
      decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(LoopdRadius.section)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: c.vaultSolid, borderRadius: BorderRadius.circular(17)),
            child: const Icon(Icons.note_add_outlined, size: 26, color: white),
          ),
          const SizedBox(height: 14),
          Text('Add your first document', style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 18)),
          const SizedBox(height: LoopdSpace.xs),
          Text(
            'A PDF or a photo of your PAN card, a policy or a certificate. Loopd keeps an encrypted copy on this '
            'phone; the original stays where it is.',
            style: LoopdType.body.copyWith(color: c.textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _PillButton(
                  key: VaultScreen.chooseFileKey,
                  label: 'Choose a file',
                  icon: Icons.folder_outlined,
                  filled: true,
                  onTap: () => showAddDocumentSheet(context, start: VaultSource.file),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PillButton(
                  key: VaultScreen.takePhotoKey,
                  label: 'Take a photo',
                  icon: Icons.photo_camera_outlined,
                  filled: false,
                  onTap: () => showAddDocumentSheet(context, start: VaultSource.camera),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.icon, required this.filled, required this.onTap, super.key});

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = filled ? const Color(0xFFFFFFFF) : c.vault;
    return LoopdPressable(
      onTap: onTap,
      label: label,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: filled ? c.vaultSolid : null,
          border: filled ? null : Border.all(color: c.vault, width: 1.5),
          borderRadius: BorderRadius.circular(24),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: LoopdSpace.sm),
                Text(
                  label,
                  style: LoopdType.label.copyWith(color: fg, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
