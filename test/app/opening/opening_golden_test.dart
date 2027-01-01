@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/opening/opening_scene.dart';

/// Every festival's opening screen, part of the way in and at the end.
void main() {
  for (final seconds in [1.3, 3.4]) {
    testWidgets('the 14 scenes at $seconds s', (tester) async {
      tester.view
        ..physicalSize = const Size(7 * 260 + 80, 2 * 578 + 30)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final files = Directory('assets/openings').listSync().whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(files, hasLength(14));
      await tester.pumpWidget(
        ColoredBox(
          color: const Color(0xFFCFD3DB),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final file in files)
                  SizedBox(
                    width: 260,
                    height: 578,
                    child: CustomPaint(painter: _At(OpeningScene.parse(file.readAsStringSync()), seconds)),
                  ),
              ],
            ),
          ),
        ),
      );
      await expectLater(find.byType(ColoredBox), matchesGoldenFile('goldens/openings_${seconds}s.png'));
    });
  }
}

class _At extends CustomPainter {
  _At(this.scene, this.seconds);

  final OpeningScene scene;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, size, seconds);

  @override
  bool shouldRepaint(_At old) => false;
}
