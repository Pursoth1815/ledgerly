import 'dart:async';

import 'package:loopd/design_system/components/loopd_edge_glow.dart';
import 'package:loopd/design_system/components/loopd_ocean_card.dart';
import 'package:loopd/design_system/components/loopd_pull_to_check.dart';
import 'package:loopd/design_system/components/loopd_rising_background.dart';
import 'package:loopd/design_system/components/loopd_shimmer.dart';
import 'package:loopd/design_system/components/loopd_toast.dart';
import 'package:loopd/design_system/components/loopd_voice_art.dart';
import 'package:loopd/features/capture/presentation/decide_deck.dart';

/// Runs before every test file: the loading shimmer, the rising icons, the
/// edge glow, the pull's beam, the spending card's waves, the light behind Decide for
/// me's answer and the listening screen's light stand still, so `pumpAndSettle` is never kept waiting by them.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LoopdShimmer.animate = false;
  LoopdToast.animate = false;
  LoopdRisingBackground.animate = false;
  LoopdEdgeGlow.animate = false;
  LoopdPullToCheck.animate = false;
  LoopdOceanCard.animate = false;
  DecideDeck.animate = false;
  LoopdVoiceArt.animate = false;
  await testMain();
}
