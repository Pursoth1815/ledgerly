/// The capture sheet (proposal sections 3 and 10), speaking to it (ADR 0028), and Save to Loopd for
/// text shared or selected in another app (mockup 8c) or a file shared into
/// Loopd (V9). Public file of the feature.
library;

export 'domain/trip_plan.dart' show tripPlan;
export 'presentation/capture_sheet.dart' show CaptureShortcut, showCaptureSheet;
export 'presentation/save_to_loopd_sheet.dart'
    show SaveAs, SaveToLoopdSheet, showSaveFileToLoopdSheet, showSaveToLoopdSheet, taskFromText;
export 'presentation/voice_screen.dart' show VoiceScreen, showVoiceScreen;
