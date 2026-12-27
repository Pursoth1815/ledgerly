// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_answers_setting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ProfileAnswersSetting)
final profileAnswersSettingProvider = ProfileAnswersSettingProvider._();

final class ProfileAnswersSettingProvider extends $AsyncNotifierProvider<ProfileAnswersSetting, ProfileAnswers> {
  ProfileAnswersSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileAnswersSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileAnswersSettingHash();

  @$internal
  @override
  ProfileAnswersSetting create() => ProfileAnswersSetting();
}

String _$profileAnswersSettingHash() => r'6a3c95af4d25082a05b208322c0781d3172599e6';

abstract class _$ProfileAnswersSetting extends $AsyncNotifier<ProfileAnswers> {
  FutureOr<ProfileAnswers> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ProfileAnswers>, ProfileAnswers>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ProfileAnswers>, ProfileAnswers>,
              AsyncValue<ProfileAnswers>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
