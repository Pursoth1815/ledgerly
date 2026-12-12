// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where backup stands, for the Backup & restore page.

@ProviderFor(backupStatus)
final backupStatusProvider = BackupStatusProvider._();

/// Where backup stands, for the Backup & restore page.

final class BackupStatusProvider
    extends $FunctionalProvider<AsyncValue<BackupStatus>, BackupStatus, Stream<BackupStatus>>
    with $FutureModifier<BackupStatus>, $StreamProvider<BackupStatus> {
  /// Where backup stands, for the Backup & restore page.
  BackupStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupStatusHash();

  @$internal
  @override
  $StreamProviderElement<BackupStatus> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<BackupStatus> create(Ref ref) {
    return backupStatus(ref);
  }
}

String _$backupStatusHash() => r'786a34244ffef28f29399421f55bc38b2472ed20';

/// The weekly switch, and why the last weekly run failed.

@ProviderFor(weeklyBackup)
final weeklyBackupProvider = WeeklyBackupProvider._();

/// The weekly switch, and why the last weekly run failed.

final class WeeklyBackupProvider
    extends $FunctionalProvider<AsyncValue<WeeklyStatus>, WeeklyStatus, Stream<WeeklyStatus>>
    with $FutureModifier<WeeklyStatus>, $StreamProvider<WeeklyStatus> {
  /// The weekly switch, and why the last weekly run failed.
  WeeklyBackupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weeklyBackupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weeklyBackupHash();

  @$internal
  @override
  $StreamProviderElement<WeeklyStatus> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<WeeklyStatus> create(Ref ref) {
    return weeklyBackup(ref);
  }
}

String _$weeklyBackupHash() => r'2a31fe3bdbe07d2d9c3f8ec709981f9d3721c907';
