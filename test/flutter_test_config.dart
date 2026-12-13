import 'dart:async';

import 'package:loopd/design_system/components/loopd_edge_glow.dart';
import 'package:loopd/design_system/components/loopd_ocean_card.dart';
import 'package:loopd/design_system/components/loopd_pull_to_check.dart';
import 'package:loopd/design_system/components/loopd_rising_background.dart';
import 'package:loopd/design_system/components/loopd_shimmer.dart';
import 'package:loopd/design_system/components/loopd_toast.dart';

/// Runs before every test file: the loading shimmer, the rising icons, the
/// edge glow, the pull's beam and the spending card's waves stand still, so `pumpAndSettle` is never kept waiting by them.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LoopdShimmer.animate = false;
  LoopdToast.animate = false;
  LoopdRisingBackground.animate = false;
  LoopdEdgeGlow.animate = false;
  LoopdPullToCheck.animate = false;
  LoopdOceanCard.animate = false;
  await testMain();
}
