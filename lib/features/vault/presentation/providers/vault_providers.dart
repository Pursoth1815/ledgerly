import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/security/device_auth.dart';
import '../../../../core/settings/vault_lock_setting.dart';
import '../../../../core/vault/vault_engine.dart';
import '../../../../core/vault/vault_types.dart';
import '../../../app_lock/app_lock.dart';

part 'vault_providers.g.dart';

/// Today's date and time for the Vault's pages; fixed in tests.
@Riverpod(keepAlive: true)
DateTime Function() vaultClock(Ref ref) => DateTime.now;

/// Every Vault category, with its document count, in Vault order.
@riverpod
Stream<List<VaultCategory>> vaultCategories(Ref ref) => ref.watch(vaultEngineProvider).watchCategories();

/// Every document, newest first.
@riverpod
Stream<List<VaultDocument>> vaultDocuments(Ref ref) => ref.watch(vaultEngineProvider).watchDocuments();

/// One document; null once it is deleted.
@riverpod
Future<VaultDocument?> vaultDocument(Ref ref, String id) async {
  final documents = await ref.watch(vaultDocumentsProvider.future);
  return documents.where((d) => d.id == id).firstOrNull;
}

/// What the Vault tile on More says: how many documents, and how many expire
/// soon.
typedef VaultSummary = ({int documents, int expiring});

@riverpod
Future<VaultSummary> vaultSummary(Ref ref) async {
  final documents = await ref.watch(vaultDocumentsProvider.future);
  final today = ref.watch(vaultClockProvider)();
  return (documents: documents.length, expiring: documents.where((d) => d.expiringSoon(today)).length);
}

/// Whether opening the Vault asks for the fingerprint, face or PIN: when
/// Vault lock is on, and always while App lock is off, so the Vault is never
/// left without a lock (owner, 11 Dec 2026).
@riverpod
bool vaultNeedsCheck(Ref ref) {
  final appLockOn = ref.watch(appLockProvider.select((lock) => lock.settings.enabled));
  final vaultLockOn = ref.watch(vaultLockSettingProvider).value ?? true;
  return vaultLockOn || !appLockOn;
}

/// Whether the Vault is open for now (round 33, V1). It asks once each time
/// the Vault is opened, stays open while you move between the Vault, a
/// category and a document, and locks again when you leave the Vault or
/// Loopd leaves the screen. While Loopd is inside the Vault, screenshots are
/// blocked and it is hidden in recent apps (proposal section 8).
@Riverpod(keepAlive: true)
class VaultUnlock extends _$VaultUnlock {
  bool _checking = false;
  bool _inside = false;

  DeviceAuth get _device => ref.read(deviceAuthProvider);

  @override
  bool build() {
    final listener = AppLifecycleListener(
      onStateChange: (lifecycle) {
        // Loopd's own errands (the file picker, the camera, the fingerprint
        // prompt) are not leaving.
        final away = lifecycle == AppLifecycleState.hidden || lifecycle == AppLifecycleState.paused;
        if (away && !OutsideActivity.active) state = false;
      },
    );
    ref.onDispose(listener.dispose);
    return false;
  }

  /// Asks for the phone's check; opens the Vault when it passes. A phone
  /// with no fingerprint, face or screen lock has nothing to ask, and opens
  /// it.
  Future<void> unlock() async {
    if (_checking || state) return;
    _checking = true;
    try {
      final ok =
          !await _device.canCheckOwner() ||
          await _device.checkOwner(title: 'Open the Vault', subtitle: 'Fingerprint, face or your phone’s PIN');
      if (ok) state = true;
    } finally {
      _checking = false;
    }
  }

  /// The app's router says when Loopd goes into the Vault and out of it.
  /// Leaving locks it, and gives the window back to App lock's choice.
  void setInside({required bool inside}) {
    if (inside == _inside) return;
    _inside = inside;
    if (!inside) state = false;
    final appLockOn = ref.read(appLockProvider).settings.enabled;
    unawaited(_device.setPrivateWindow(inside || appLockOn));
  }
}

/// Whether the Vault's content can show now.
@riverpod
bool vaultOpen(Ref ref) => !ref.watch(vaultNeedsCheckProvider) || ref.watch(vaultUnlockProvider);

/// The expiry date as the Vault shows it, such as "14 Mar 2031", without the
/// year when it is this year's, unless [year].
String vaultDate(DateTime date, DateTime today, {bool year = false}) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final month = months[date.month - 1];
  return date.year == today.year && !year ? '${date.day} $month' : '${date.day} $month ${date.year}';
}

/// A document's name from its file's name, to fill in the Name box (owner,
/// 11 Dec 2026): "passport-scan.pdf" becomes "Passport scan". Null when
/// nothing is left.
String? documentNameFrom(String fileName) {
  var name = fileName.trim();
  // Drops the extension, such as .pdf or .jpeg.
  name = name.replaceFirst(RegExp(r'\.[A-Za-z0-9]{1,5}$'), '');
  name = name.replaceAll(RegExp(r'[_\-.+]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (name.isEmpty) return null;
  name = name[0].toUpperCase() + name.substring(1);
  if (name.length > VaultRules.nameMax) name = name.substring(0, VaultRules.nameMax).trim();
  return name;
}

/// A file's size, such as "1.4 MB" or "210 KB".
String fileSize(int bytes) {
  if (bytes >= 1000 * 1000) return '${(bytes / (1000 * 1000)).toStringAsFixed(1)} MB';
  return '${(bytes / 1000).ceil()} KB';
}

/// "PDF · 2 pages" or "Photo".
String fileKindText(VaultFile file) => switch (file.kind) {
  VaultFileKind.pdf => file.pages == 1 ? 'PDF · 1 page' : 'PDF · ${file.pages} pages',
  VaultFileKind.image => 'Photo',
};

/// When the expiry reminder comes, as the details sheet says (V5): 9:00 am,
/// 14 days before; on the next morning when that day has passed; none once it
/// has expired. Kotlin shows the reminder itself (V10, ADR 0008).
String? reminderText(DateTime expires, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(expires.year, expires.month, expires.day);
  if (day.isBefore(today)) return 'Already expired · no reminder';
  if (day == today) return 'Expires today · no reminder';
  final remind = DateTime(day.year, day.month, day.day - VaultRules.remindDaysBefore);
  if (remind.isAfter(today)) {
    return 'Reminder on ${vaultDate(remind, now)} at 9:00 am, ${VaultRules.remindDaysBefore} days before';
  }
  return 'Reminder tomorrow at 9:00 am';
}
