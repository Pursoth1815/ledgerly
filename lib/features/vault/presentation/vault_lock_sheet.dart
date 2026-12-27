import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_paths.dart';
import '../../../core/settings/vault_lock_setting.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_rising_background.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/vault_providers.dart';

/// Opens the Vault from More: when it is locked, the lock sheet asks first,
/// over More, and the Vault opens only once it is unlocked (owner, 12 Dec
/// 2026: the lock is a sheet, not a page with the tab bar under it).
Future<void> openVault(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(vaultOpenProvider)) {
    final open = await showVaultLockSheet(context);
    if (!open || !context.mounted) return;
  }
  context.go(RoutePaths.vault);
}

/// Runs [action], which shows or shares documents outside the Vault, such as
/// the resume in Profile (Phase 12, part 2). A locked Vault asks first. Until
/// it ends, screenshots are blocked as in the Vault; then it locks again.
Future<void> withVaultOpen(BuildContext context, Future<void> Function() action) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Read first, so a Vault lock that is off is not taken as on, and kept
  // until the end: outside the Vault nothing else may be listening to it.
  final setting = container.listen(vaultLockSettingProvider, (_, _) {});
  try {
    await container.read(vaultLockSettingProvider.future);
    if (!context.mounted) return;
    if (!container.read(vaultOpenProvider)) {
      final open = await showVaultLockSheet(context);
      if (!open || !context.mounted) return;
    }
    final vault = container.read(vaultUnlockProvider.notifier)..setInside(inside: true);
    try {
      await action();
    } finally {
      vault.setInside(inside: false);
    }
  } finally {
    setting.close();
  }
}

/// V1, as a sheet: the Vault is locked, with Unlock, over Loopd's rising
/// icons, as on the lock screen (owner, 12 Dec 2026). It asks for the
/// fingerprint, face or PIN at once, and closes by itself once the Vault is
/// open. True when it was unlocked. Only one sheet shows at a time: a
/// reminder can open the Vault and a document under it at once, and both
/// pages wait on the same sheet.
Future<bool> showVaultLockSheet(BuildContext context) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final showing = _showing[navigator];
  if (showing != null) return showing;
  final asked = _askOnce(context).whenComplete(() => _showing[navigator] = null);
  _showing[navigator] = asked;
  return asked;
}

/// The sheet showing now, by the navigator it shows in.
final _showing = Expando<Future<bool>>('vault lock sheet');

Future<bool> _askOnce(BuildContext context) async {
  final c = context.colors;
  final open = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: c.surface,
    barrierColor: c.scrim,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(LoopdRadius.sheet))),
    builder: (_) => const VaultLockSheet(),
  );
  return open ?? false;
}

class VaultLockSheet extends ConsumerStatefulWidget {
  const VaultLockSheet({super.key});

  static const unlockKey = ValueKey('vault-unlock');

  @override
  ConsumerState<VaultLockSheet> createState() => _VaultLockSheetState();
}

class _VaultLockSheetState extends ConsumerState<VaultLockSheet> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(vaultOpenProvider, (_, open) {
      if (open) _close();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(vaultOpenProvider)) {
        _close();
      } else {
        _unlock();
      }
    });
  }

  void _unlock() => ref.read(vaultUnlockProvider.notifier).unlock().ignore();

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    // Its own route, even when another page went over it meanwhile.
    final route = ModalRoute.of(context);
    if (route == null || route.isCurrent) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).removeRoute(route, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const white = Color(0xFFFFFFFF);
    return SizedBox(
      height: 520,
      child: LoopdRisingBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, 10, LoopdSpace.gutter, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3)),
                ),
              ),
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(color: c.vaultSolid, borderRadius: BorderRadius.circular(32)),
                  child: const Icon(Icons.shield_outlined, size: 46, color: white),
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(
                  'The Vault is locked',
                  textAlign: TextAlign.center,
                  style: LoopdType.title.copyWith(color: c.textPrimary),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Confirm it’s you with your fingerprint, face or PIN to see your documents.',
                textAlign: TextAlign.center,
                style: LoopdType.body.copyWith(color: c.textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              LoopdPressable(
                key: VaultLockSheet.unlockKey,
                label: 'Unlock',
                onTap: _unlock,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(color: c.vaultSolid, borderRadius: BorderRadius.circular(28)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.fingerprint_rounded, size: 20, color: white),
                      const SizedBox(width: LoopdSpace.sm),
                      Text('Unlock', style: LoopdType.heading.copyWith(color: white)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'It asks each time you open the Vault. Change it in More › Vault lock.',
                textAlign: TextAlign.center,
                style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
