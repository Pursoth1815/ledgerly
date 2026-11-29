// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether SMS capture is on, for the switch in More. Turning it on the
/// first time goes through the setup sheet; after that the switch turns it
/// on and off, and capture carries on from where it stopped.

@ProviderFor(SmsCaptureOn)
final smsCaptureOnProvider = SmsCaptureOnProvider._();

/// Whether SMS capture is on, for the switch in More. Turning it on the
/// first time goes through the setup sheet; after that the switch turns it
/// on and off, and capture carries on from where it stopped.
final class SmsCaptureOnProvider extends $AsyncNotifierProvider<SmsCaptureOn, bool> {
  /// Whether SMS capture is on, for the switch in More. Turning it on the
  /// first time goes through the setup sheet; after that the switch turns it
  /// on and off, and capture carries on from where it stopped.
  SmsCaptureOnProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'smsCaptureOnProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$smsCaptureOnHash();

  @$internal
  @override
  SmsCaptureOn create() => SmsCaptureOn();
}

String _$smsCaptureOnHash() => r'090c483231532e3e34dd9eab236aeb28a65dc440';

/// Whether SMS capture is on, for the switch in More. Turning it on the
/// first time goes through the setup sheet; after that the switch turns it
/// on and off, and capture carries on from where it stopped.

abstract class _$SmsCaptureOn extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element as $ClassProviderElement<AnyNotifier<AsyncValue<bool>, bool>, AsyncValue<bool>, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
