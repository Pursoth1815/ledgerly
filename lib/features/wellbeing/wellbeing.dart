/// Digital Wellbeing: Screen time (proposal section 9, mockup 11, round 34).
/// Public file of the feature.
///
/// `app/` puts Screen time over the tabs, opened from More's tile and
/// Today's hourglass, and shows today's total on More's tile. Android only:
/// both entries are hidden on iOS.
library;

export 'presentation/providers/screen_time_providers.dart' show screenTimeDataProvider;
export 'presentation/screen_time_screen.dart' show ScreenTimeScreen;
