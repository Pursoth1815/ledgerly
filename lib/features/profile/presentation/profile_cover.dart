import 'package:flutter/material.dart';

import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_logo.dart';
import '../../../design_system/components/loopd_ocean_card.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import 'profile_avatar.dart';

/// The top of Profile (28f, option A; owner, 27 Dec 2026): the Money card's
/// ocean colours with Loopd's curve, from edge to edge of the sheet, and the
/// picture in the middle over their edge. Edit and Close sit on the colours.
class ProfileCover extends StatelessWidget {
  const ProfileCover({required this.photo, required this.onEdit, super.key});

  final VaultFile? photo;
  final VoidCallback onEdit;

  static const _height = 128.0;
  static const _picture = 104.0;
  static const _ring = 5.0;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, VoidCallback onTap) => Semantics(
      container: true,
      child: LoopdRoundButton(
        icon: icon,
        label: label,
        background: const Color(0x47000000),
        foreground: LoopdOceanCard.white,
        onTap: onTap,
      ),
    );
    return SizedBox(
      height: _height + _picture / 2 + _ring,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: _height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1, -0.6),
                  end: Alignment(1, 0.6),
                  colors: LoopdOceanCard.colours,
                  stops: [0, 0.45, 1],
                ),
              ),
              child: CustomPaint(painter: _CurvePainter()),
            ),
          ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                key: LoopdSheet.handleKey,
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: const Color(0x8CFFFFFF), borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
          Positioned(
            top: 28,
            right: LoopdSpace.gutter,
            child: Row(
              children: [
                button(Icons.edit_outlined, 'Edit profile', onEdit),
                const SizedBox(width: LoopdSpace.sm),
                button(Icons.close_rounded, 'Close', () => Navigator.of(context).pop()),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.all(_ring),
              decoration: BoxDecoration(color: context.colors.surface, shape: BoxShape.circle),
              child: ProfileAvatar(photo: photo, size: _picture),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loopd's curve, large and faint, at the right end.
class _CurvePainter extends CustomPainter {
  const _CurvePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const scale = 190 / 70;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width - 172, -30)
      ..scale(scale)
      ..translate(-14, -8)
      ..drawPath(
        LoopdLogo.line,
        Paint()
          ..color = const Color(0x29FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CurvePainter old) => false;
}
