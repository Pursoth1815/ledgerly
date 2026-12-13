import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/vault/vault_engine.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_chip.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_rising_background.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_swipe_action.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/vault_providers.dart';
import 'vault_lock_sheet.dart';

/// A Vault category's deep colour (white icon on it).
Color vaultColour(int colour) => LoopdCategoryColours.vaultAt(colour);

/// What went wrong with a file, in the Vault's words.
String vaultFileFailureText(FileFailure failure) => switch (failure) {
  FileFailure.unsupported => 'Pick a PDF or a photo.',
  FileFailure.tooBig => 'That file is over 20 MB. Pick a smaller one.',
  FileFailure.unreadable => "That file can't be opened. If the PDF has a password, save a copy without one.",
  FileFailure.missing => 'This file is not on this phone any more. Delete the document and add it again.',
  FileFailure.keystoreUnavailable => "The phone's key store did not answer. Try again.",
};

/// The small PDF or JPG tile before a document's name (10b, V3), in its
/// category's colour.
class VaultFileTile extends StatelessWidget {
  const VaultFileTile({required this.kind, required this.colour, super.key});

  final VaultFileKind kind;
  final int colour;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = vaultColour(colour);
    return Container(
      width: 40,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: base.withValues(alpha: dark ? 0.2 : 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        kind == VaultFileKind.pdf ? 'PDF' : 'JPG',
        style: LoopdType.micro.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: dark ? Color.lerp(base, const Color(0xFFFFFFFF), 0.4) : base,
        ),
      ),
    );
  }
}

/// The amber chip with the days left, or the red Expired chip (V3); null
/// when the date is further than [VaultRules.soonDays] days away or not set.
Widget? expiryChip(BuildContext context, VaultDocument document, DateTime today) {
  final c = context.colors;
  final days = document.daysLeft(today);
  if (days == null || days > VaultRules.soonDays) return null;
  if (days < 0) return LoopdBadge(label: 'Expired', color: c.danger, tint: c.dangerTint);
  final label = switch (days) {
    0 => 'Today',
    1 => '1 day',
    _ => '$days days',
  };
  return LoopdBadge(label: label, color: c.lending, tint: c.lendingTint);
}

/// The line under a document's name: its file, and its expiry or when it
/// was added.
String documentMeta(VaultDocument document, DateTime today, {String? category}) {
  final expires = document.expiresOn;
  final when = expires == null
      ? 'added ${vaultDate(document.createdAt, today)}'
      : (document.daysLeft(today)! < 0 ? 'expired ' : 'expires ') + vaultDate(expires, today);
  return [?category, fileKindText(document.file), when].join(' · ');
}

/// A document's row in a list (10b's Recent, V3).
class DocumentListRow extends StatelessWidget {
  const DocumentListRow({
    required this.document,
    required this.colour,
    required this.today,
    required this.onTap,
    this.onDelete,
    this.category,
    this.divider = true,
    super.key,
  });

  final VaultDocument document;
  final int colour;
  final DateTime today;
  final VoidCallback onTap;

  /// Swiping the row left shows Delete, as for a trip in Travel (owner, 11
  /// Dec 2026).
  final VoidCallback? onDelete;

  static Key deleteKey(String documentId) => ValueKey('vault-delete-$documentId');

  /// The category's name, on the Vault's own lists.
  final String? category;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final chip = expiryChip(context, document, today);
    final row = LoopdPressable(
      onTap: onTap,
      label: document.name,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        // Solid, so the row covers Delete until it slides.
        decoration: BoxDecoration(
          color: c.surface,
          border: divider ? Border(bottom: BorderSide(color: c.line)) : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: LoopdSpace.md),
        child: Row(
          children: [
            VaultFileTile(kind: document.file.kind, colour: colour),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    documentMeta(document, today, category: category),
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (chip != null) ...[const SizedBox(width: LoopdSpace.sm), chip],
          ],
        ),
      ),
    );
    final delete = onDelete;
    if (delete == null) return row;
    return LoopdSwipeAction(
      label: 'Delete',
      actionKey: deleteKey(document.id),
      radius: LoopdRadius.tile,
      onAction: delete,
      child: row,
    );
  }
}

/// Deletes [document], with Undo on the toast (V6, and a swipe on a row).
Future<void> deleteVaultDocument(BuildContext context, WidgetRef ref, VaultDocument document) async {
  final vault = ref.read(vaultEngineProvider);
  final VaultDocument deleted;
  try {
    deleted = await vault.deleteDocument(document.id);
  } on VaultException {
    // Already gone.
    return;
  }
  if (!context.mounted) return;
  showLoopdToast(
    context,
    'Deleted ${deleted.name}',
    action: 'Undo',
    onAction: () => vault.restoreDocument(deleted),
    kind: LoopdToastKind.deleted,
  );
}

/// A list of rows on a card (10b's Recent, V3).
class VaultListCard extends StatelessWidget {
  const VaultListCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      // A row sliding left to show Delete stays inside the card.
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.xs),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(LoopdRadius.card),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// The round Back button at the top of a Vault page.
class VaultBackButton extends StatelessWidget {
  const VaultBackButton({this.label = 'Back', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdRoundButton(
      icon: Icons.arrow_back_rounded,
      label: label,
      background: c.surfaceRaised,
      foreground: c.textPrimary,
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}

/// An outlined pill in a page's header, such as Edit (V3) or Details (V7).
class VaultHeaderButton extends StatelessWidget {
  const VaultHeaderButton({required this.label, required this.onTap, this.icon, super.key});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: label,
      child: Container(
        height: LoopdSize.minTouch,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(LoopdSize.minTouch / 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 16, color: c.textPrimary), const SizedBox(width: 6)],
            Text(label, style: LoopdType.label.copyWith(color: c.textPrimary)),
          ],
        ),
      ),
    );
  }
}

/// Shows a Vault page's content only once the Vault is open. Until then the
/// page is Loopd's rising icons, with the lock sheet over it (V1; owner,
/// 12 Dec 2026), as when a reminder opens a document. Closing the sheet
/// without unlocking goes back to More.
class VaultGate extends ConsumerStatefulWidget {
  const VaultGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<VaultGate> createState() => _VaultGateState();
}

class _VaultGateState extends ConsumerState<VaultGate> {
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<void> _ask() async {
    if (!mounted || _asking || ref.read(vaultOpenProvider)) return;
    _asking = true;
    final open = await showVaultLockSheet(context);
    _asking = false;
    if (!open && mounted) context.go(RoutePaths.more);
  }

  @override
  Widget build(BuildContext context) {
    // Locked again while it shows, such as after Loopd left the screen.
    ref.listen(vaultOpenProvider, (_, open) {
      if (!open) WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    });
    if (ref.watch(vaultOpenProvider)) return widget.child;
    return const LoopdRisingBackground(child: SizedBox.expand());
  }
}
