// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'journey_reminders.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(journeyReminders)
final journeyRemindersProvider = JourneyRemindersProvider._();

final class JourneyRemindersProvider extends $FunctionalProvider<JourneyReminders, JourneyReminders, JourneyReminders>
    with $Provider<JourneyReminders> {
  JourneyRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'journeyRemindersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$journeyRemindersHash();

  @$internal
  @override
  $ProviderElement<JourneyReminders> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  JourneyReminders create(Ref ref) {
    return journeyReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JourneyReminders value) {
    return $ProviderOverride(origin: this, providerOverride: $SyncValueProvider<JourneyReminders>(value));
  }
}

String _$journeyRemindersHash() => r'22b0b7b84605873203116eeba078d566f40ca85b';
