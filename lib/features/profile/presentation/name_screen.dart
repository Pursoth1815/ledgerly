import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_logo.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_rising_background.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'name_form.dart';

/// Asks for the owner's name on the first open (screen 10o; owner, 30 Nov
/// 2026): a bottom sheet, with the logo and the app's name centred above it,
/// over the same rising icons as the lock screen. Nothing about the lock.
///
/// It looks like a sheet but is part of the screen, so it can't be closed
/// without a name.
class NameScreen extends StatelessWidget {
  const NameScreen({required this.onRestore, super.key});

  /// Opens Restore from a backup, which brings the name back too (31).
  final void Function(BuildContext context) onRestore;

  static const restoreKey = ValueKey('name-restore');

  /// Below this height, such as with the keyboard open on a small phone,
  /// the logo and name are left out rather than squeezed.
  static const _brandHeight = 200.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: LoopdRisingBackground(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, above) =>
                        above.maxHeight < _brandHeight ? const SizedBox.shrink() : const Center(child: _Brand()),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxHeight),
                  child: Material(
                    color: c.surface,
                    clipBehavior: Clip.antiAlias,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(LoopdRadius.sheet)),
                    child: SafeArea(
                      top: false,
                      child: LoopdSheet(
                        title: 'What’s your name?',
                        // Scrolls, so the keyboard or large text never hides
                        // the button.
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const NameForm(buttonLabel: 'Continue'),
                              const SizedBox(height: LoopdSpace.sm),
                              _RestoreLine(onTap: () => onRestore(context)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Used Loopd before? Restore a backup", under Continue.
class _RestoreLine extends StatelessWidget {
  const _RestoreLine({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      key: NameScreen.restoreKey,
      onTap: onTap,
      label: 'Used Loopd before? Restore a backup',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: Text.rich(
            TextSpan(
              text: 'Used Loopd before? ',
              children: [
                TextSpan(
                  text: 'Restore a backup',
                  style: TextStyle(color: c.vault, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LoopdLogo(),
        const SizedBox(height: LoopdSpace.lg),
        Text(
          'Loopd',
          style: LoopdType.display.copyWith(color: context.colors.textPrimary, fontSize: 40, letterSpacing: -1),
        ),
      ],
    ),
  );
}
