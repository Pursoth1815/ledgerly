// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_photo_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The profile picture's file; null when there is none.

@ProviderFor(ProfilePhoto)
final profilePhotoProvider = ProfilePhotoProvider._();

/// The profile picture's file; null when there is none.
final class ProfilePhotoProvider extends $AsyncNotifierProvider<ProfilePhoto, VaultFile?> {
  /// The profile picture's file; null when there is none.
  ProfilePhotoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profilePhotoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profilePhotoHash();

  @$internal
  @override
  ProfilePhoto create() => ProfilePhoto();
}

String _$profilePhotoHash() => r'83064d8b03ab767774084f6edcf3b1eb32fc8871';

/// The profile picture's file; null when there is none.

abstract class _$ProfilePhoto extends $AsyncNotifier<VaultFile?> {
  FutureOr<VaultFile?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<VaultFile?>, VaultFile?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<VaultFile?>, VaultFile?>,
              AsyncValue<VaultFile?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
