// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Spending in [month]'s calendar month so far, for the Spending card. Today's
/// own total is the part of it dated today.

@ProviderFor(todayMonthSpending)
final todayMonthSpendingProvider = TodayMonthSpendingFamily._();

/// Spending in [month]'s calendar month so far, for the Spending card. Today's
/// own total is the part of it dated today.

final class TodayMonthSpendingProvider
    extends $FunctionalProvider<AsyncValue<SpendingReport>, SpendingReport, Stream<SpendingReport>>
    with $FutureModifier<SpendingReport>, $StreamProvider<SpendingReport> {
  /// Spending in [month]'s calendar month so far, for the Spending card. Today's
  /// own total is the part of it dated today.
  TodayMonthSpendingProvider._({required TodayMonthSpendingFamily super.from, required DateTime super.argument})
    : super(
        retry: null,
        name: r'todayMonthSpendingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayMonthSpendingHash();

  @override
  String toString() {
    return r'todayMonthSpendingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SpendingReport> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<SpendingReport> create(Ref ref) {
    final argument = this.argument as DateTime;
    return todayMonthSpending(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TodayMonthSpendingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$todayMonthSpendingHash() => r'00e98612ffc2d234545f85eabc5ebef4976f5ead';

/// Spending in [month]'s calendar month so far, for the Spending card. Today's
/// own total is the part of it dated today.

final class TodayMonthSpendingFamily extends $Family with $FunctionalFamilyOverride<Stream<SpendingReport>, DateTime> {
  TodayMonthSpendingFamily._()
    : super(
        retry: null,
        name: r'todayMonthSpendingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Spending in [month]'s calendar month so far, for the Spending card. Today's
  /// own total is the part of it dated today.

  TodayMonthSpendingProvider call(DateTime month) => TodayMonthSpendingProvider._(argument: month, from: this);

  @override
  String toString() => r'todayMonthSpendingProvider';
}

/// Every trip, so Today knows whether Trips this week has anything to show.

@ProviderFor(todayTrips)
final todayTripsProvider = TodayTripsProvider._();

/// Every trip, so Today knows whether Trips this week has anything to show.

final class TodayTripsProvider extends $FunctionalProvider<AsyncValue<List<Trip>>, List<Trip>, Stream<List<Trip>>>
    with $FutureModifier<List<Trip>>, $StreamProvider<List<Trip>> {
  /// Every trip, so Today knows whether Trips this week has anything to show.
  TodayTripsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayTripsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayTripsHash();

  @$internal
  @override
  $StreamProviderElement<List<Trip>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Trip>> create(Ref ref) {
    return todayTrips(ref);
  }
}

String _$todayTripsHash() => r'9a8d323dfbb3b0e6f8dc80f06bc463e6b479f3e3';

/// Every task, so Today knows whether the Tasks card has anything to show.

@ProviderFor(todayTasks)
final todayTasksProvider = TodayTasksProvider._();

/// Every task, so Today knows whether the Tasks card has anything to show.

final class TodayTasksProvider extends $FunctionalProvider<AsyncValue<List<Task>>, List<Task>, Stream<List<Task>>>
    with $FutureModifier<List<Task>>, $StreamProvider<List<Task>> {
  /// Every task, so Today knows whether the Tasks card has anything to show.
  TodayTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<Task>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<Task>> create(Ref ref) {
    return todayTasks(ref);
  }
}

String _$todayTasksHash() => r'86ddb867052b16d5f155a2e4e2e4ac16df1897b9';

/// Where backup stands, for the Backup card.

@ProviderFor(todayBackupStatus)
final todayBackupStatusProvider = TodayBackupStatusProvider._();

/// Where backup stands, for the Backup card.

final class TodayBackupStatusProvider
    extends $FunctionalProvider<AsyncValue<BackupStatus>, BackupStatus, Stream<BackupStatus>>
    with $FutureModifier<BackupStatus>, $StreamProvider<BackupStatus> {
  /// Where backup stands, for the Backup card.
  TodayBackupStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayBackupStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayBackupStatusHash();

  @$internal
  @override
  $StreamProviderElement<BackupStatus> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<BackupStatus> create(Ref ref) {
    return todayBackupStatus(ref);
  }
}

String _$todayBackupStatusHash() => r'8df3c5cdcb58e8edf040c82810ec35d4a17bf4cc';

/// The card bills to show on [day] (B1 to B4), as payments and expenses
/// change. A new day reads them again.

@ProviderFor(todayBills)
final todayBillsProvider = TodayBillsFamily._();

/// The card bills to show on [day] (B1 to B4), as payments and expenses
/// change. A new day reads them again.

final class TodayBillsProvider
    extends $FunctionalProvider<AsyncValue<List<TodayBill>>, List<TodayBill>, Stream<List<TodayBill>>>
    with $FutureModifier<List<TodayBill>>, $StreamProvider<List<TodayBill>> {
  /// The card bills to show on [day] (B1 to B4), as payments and expenses
  /// change. A new day reads them again.
  TodayBillsProvider._({required TodayBillsFamily super.from, required DateTime super.argument})
    : super(
        retry: null,
        name: r'todayBillsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayBillsHash();

  @override
  String toString() {
    return r'todayBillsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<TodayBill>> $createElement($ProviderPointer pointer) => $StreamProviderElement(pointer);

  @override
  Stream<List<TodayBill>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return todayBills(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TodayBillsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$todayBillsHash() => r'80666d0b50e6fef7c93e7eb2c3ac260d7a1a6e05';

/// The card bills to show on [day] (B1 to B4), as payments and expenses
/// change. A new day reads them again.

final class TodayBillsFamily extends $Family with $FunctionalFamilyOverride<Stream<List<TodayBill>>, DateTime> {
  TodayBillsFamily._()
    : super(
        retry: null,
        name: r'todayBillsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The card bills to show on [day] (B1 to B4), as payments and expenses
  /// change. A new day reads them again.

  TodayBillsProvider call(DateTime day) => TodayBillsProvider._(argument: day, from: this);

  @override
  String toString() => r'todayBillsProvider';
}
