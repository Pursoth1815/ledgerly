import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/settings/vault_share_setting.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'vault_parts.dart';

/// Share (owner, 11 Dec 2026, in place of Export a copy, V8). The first
/// time, it asks whether to share a readable copy, as V8 asked for Export;
/// after that it goes straight to Android's share sheet (ADR 0010). Loopd
/// sends the copy nowhere itself: the app picked there does.
Future<void> shareVaultDocument(BuildContext context, WidgetRef ref, VaultDocument document) async {
  final setting = VaultShareSettingStore(ref.read(appDatabaseProvider));
  final files = ref.read(vaultFilesProvider);
  if (!await setting.asked()) {
    if (!context.mounted) return;
    final go = await showLoopdSheet<bool>(context: context, builder: (_) => const ShareCopySheet());
    if (!(go ?? false) || !context.mounted) return;
    await setting.markAsked();
  }
  try {
    final opened = await files.share(document.file, document.name);
    if (!opened && context.mounted) {
      showLoopdToast(context, 'Sharing could not open. Try again.', kind: LoopdToastKind.problem);
    }
  } on FileException catch (error) {
    if (context.mounted) showLoopdToast(context, vaultFileFailureText(error.failure), kind: LoopdToastKind.problem);
  }
}

/// "Share a readable copy?", asked once (V8's question, for Share). Pops
/// true for Share.
class ShareCopySheet extends StatelessWidget {
  const ShareCopySheet({super.key});

  static const shareKey = ValueKey('vault-share-go');
  static const cancelKey = ValueKey('vault-share-cancel');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: c.reviewTint, borderRadius: BorderRadius.circular(17)),
              child: Icon(Icons.lock_open_rounded, size: 26, color: c.review),
            ),
          ),
          const SizedBox(height: LoopdSpace.lg),
          Semantics(
            header: true,
            child: Text('Share a readable copy?', style: LoopdType.title.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(height: 6),
          Text(
            'The copy is not encrypted: the app you share it with, and anyone who gets the file, can open it. '
            'The document stays in the Vault too. Loopd asks this only once.',
            style: LoopdType.body.copyWith(color: c.textSecondary, height: 1.5),
          ),
          const SizedBox(height: LoopdSpace.lg),
          SizedBox(
            height: 56,
            child: LoopdButton(
              key: shareKey,
              label: 'Share',
              accent: c.vaultSolid,
              foreground: const Color(0xFFFFFFFF),
              onTap: () => Navigator.of(context).pop(true),
            ),
          ),
          const SizedBox(height: LoopdSpace.sm),
          LoopdPressable(
            key: cancelKey,
            label: 'Cancel',
            onTap: () => Navigator.of(context).pop(false),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text('Cancel', style: LoopdType.bodyStrong.copyWith(color: c.textSecondary, fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
