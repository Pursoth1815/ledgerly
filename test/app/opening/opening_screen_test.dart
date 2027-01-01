import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/opening/opening_scene.dart';
import 'package:loopd/app/opening/opening_screen.dart';

void main() {
  OpeningScene scene() => OpeningScene.parse(File('assets/openings/halloween.json').readAsStringSync());
  final covered = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Loopd is opening');
  const app = MaterialApp(home: Text('Today'));

  testWidgets('plays to the end, then Loopd opens under it', (tester) async {
    final opening = scene();
    await tester.pumpWidget(OpeningScreen(scene: opening));
    await tester.pump(const Duration(seconds: 1));
    // The data is open, but Loopd waits for the scene.
    await tester.pumpWidget(OpeningScreen(scene: opening, app: app));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Today'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Today'), findsOneWidget);
    expect(covered, findsOneWidget, reason: 'it fades away, it does not jump');
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(covered, findsNothing);
  });

  testWidgets('a tap opens Loopd at once', (tester) async {
    await tester.pumpWidget(OpeningScreen(scene: scene(), app: app));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(covered, findsNothing);
  });

  testWidgets('waits for slow data, also after a tap', (tester) async {
    final opening = scene();
    await tester.pumpWidget(OpeningScreen(scene: opening));
    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(seconds: 8));
    expect(covered, findsOneWidget);
    await tester.pumpWidget(OpeningScreen(scene: opening, app: app));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(covered, findsNothing);
  });
}
