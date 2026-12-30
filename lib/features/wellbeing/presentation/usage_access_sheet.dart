import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/usage_platform.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_setup_parts.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// Opens the usage access sheet (round 34, `UsageSetup.dc.html`, W1 and
/// W2). True once usage access is on; false or null when it was closed
/// without it.
Future<bool?> showUsageAccessSheet(BuildContext context) =>
    showLoopdSheet<bool>(context: context, builder: (_) => const UsageAccessSheet());

/// Usage access is not an Android question: Open Usage access sends the
/// owner to Android's Usage access list (W1). When Loopd comes back to the
/// screen and access is on, the sheet closes; still off, it shows the
/// restricted settings steps (W2), as SMS setup does (S2).
class UsageAccessSheet extends ConsumerStatefulWidget {
  const UsageAccessSheet({super.key});

  static const openKey = ValueKey('usage-access-open');
  static const appInfoKey = ValueKey('usage-access-app-info');
  static const openAgainKey = ValueKey('usage-access-open-again');

  @override
  ConsumerState<UsageAccessSheet> createState() => _UsageAccessSheetState();
}

class _UsageAccessSheetState extends ConsumerState<UsageAccessSheet> {
  late final AppLifecycleListener _lifecycle;

  /// W2 once the owner came back and access was still off.
  bool _stillOff = false;

  /// Whether the owner was sent to Android's Settings.
  bool _away = false;

  UsagePlatform get _platform => ref.read(usagePlatformProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _back);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _back() async {
    if (!_away) return;
    _away = false;
    final on = await _platform.hasAccess();
    if (!mounted) return;
    if (on) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _stillOff = true);
    }
  }

  void _go(Future<void> Function() open) {
    _away = true;
    open().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, subtitle, icon, colour, tint) = _stillOff
        ? (
            'Usage access is still off',
            'If Loopd’s switch was grey, Android is holding it back. Allow it once, then turn it on.',
            Icons.lock_outline_rounded,
            c.vault,
            c.vaultTint,
          )
        : (
            'See your screen time',
            'Loopd needs Usage access to count how long each app is on screen.',
            Icons.hourglass_empty_rounded,
            c.wellbeing,
            c.wellbeingTint,
          );
    return AnimatedSize(
      duration: LoopdMotion.of(context).standard,
      alignment: Alignment.topCenter,
      // Scrolls on a small phone, or with large text.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(17)),
                  child: Icon(icon, size: 26, color: colour),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: LoopdType.small.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w500,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...(_stillOff ? _blocked(c) : _allow(c)),
          ],
        ),
      ),
    );
  }

  List<Widget> _allow(LoopdColors c) => [
    SetupBordered(
      children: [
        SetupPoint(
          icon: Icons.lock_outline_rounded,
          colour: c.vault,
          tint: c.vaultTint,
          title: 'Stays on this phone',
          line: 'The figures are kept in Loopd’s locked database and never sent anywhere.',
        ),
        SetupPoint(
          icon: Icons.schedule_rounded,
          colour: c.wellbeing,
          tint: c.wellbeingTint,
          title: 'Read only when you look',
          line: 'When you open Screen time or Today, plus one small summary a day. Nothing watches all the time.',
        ),
        SetupPoint(
          icon: Icons.bar_chart_rounded,
          colour: c.textSecondary,
          tint: c.surfaceRaised,
          title: 'Trends build up from today',
          line: 'Android keeps only a few days. Loopd saves each day, so the weeks fill in.',
        ),
      ],
    ),
    const SizedBox(height: 18),
    _Note(
      text: 'Android opens its Usage access list. Tap Loopd, turn it on, then come back.',
      background: c.surfaceRaised,
      icon: c.textSecondary,
      textColour: c.textSecondary,
    ),
    const SizedBox(height: 18),
    LoopdButton(
      key: UsageAccessSheet.openKey,
      label: 'Open Usage access',
      accent: c.wellbeing,
      onTap: () => _go(_platform.openUsageAccess),
    ),
  ];

  List<Widget> _blocked(LoopdColors c) => [
    for (final (n, title, line) in const [
      ('1', 'Tap Open app info', 'It opens Loopd’s page in your phone’s Settings.'),
      ('2', 'Tap ⋮ at the top right, then Allow restricted settings', 'Confirm with your PIN or fingerprint.'),
      ('3', 'Come back and tap Open Usage access', 'Tap Loopd in the list and turn it on.'),
    ]) ...[SetupStep(number: n, title: title, line: line), const SizedBox(height: 10)],
    _Note(
      text:
          'Apps installed from a file need this once. If you already allowed restricted settings for SMS, skip to '
          'step 3.',
      background: c.vaultTint,
      icon: c.vault,
      textColour: c.textPrimary,
    ),
    const SizedBox(height: 18),
    Row(
      children: [
        Expanded(
          child: LoopdButton(
            key: UsageAccessSheet.appInfoKey,
            label: 'Open app info',
            style: LoopdButtonStyle.outlined,
            tight: true,
            onTap: () => _go(_platform.openAppInfo),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LoopdButton(
            key: UsageAccessSheet.openAgainKey,
            label: 'Open Usage access',
            accent: c.wellbeing,
            tight: true,
            onTap: () => _go(_platform.openUsageAccess),
          ),
        ),
      ],
    ),
  ];
}

/// A tinted line with an info icon.
class _Note extends StatelessWidget {
  const _Note({required this.text, required this.background, required this.icon, required this.textColour});

  final String text;
  final Color background;
  final Color icon;
  final Color textColour;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: icon),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: LoopdType.caption.copyWith(color: textColour, fontWeight: FontWeight.w500, height: 1.45),
          ),
        ),
      ],
    ),
  );
}
