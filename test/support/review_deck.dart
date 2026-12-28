import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/components/loopd_throw.dart';
import 'package:loopd/features/review/presentation/review_deck.dart';

/// What a hand does to the Review Inbox's cards (29j).
extension ReviewDeckTester on WidgetTester {
  Future<void> _slide(double way) async {
    await drag(find.byType(LoopdThrow), Offset(way, 0));
    await pumpAndSettle();
  }

  /// Slides the card in front to the right: Save, or Review.
  Future<void> slideRight() => _slide(250);

  /// Slides the card in front to the left: Delete or Dismiss.
  Future<void> slideLeft() => _slide(-250);

  /// Brings card [number], from 1, to the front with its small card.
  Future<void> bringUp(int number) async {
    await tap(find.bySemanticsLabel(RegExp('. $number of [0-9]+\$')));
    await pumpAndSettle();
  }

  /// The button under the card on the right, by its [label].
  Future<void> tapRight(String label) async {
    final button = find.byKey(ReviewDeck.rightKey);
    expect(find.descendant(of: button, matching: find.text(label)), findsOneWidget);
    await ensureVisible(button);
    await pumpAndSettle();
    await tap(button);
    await pumpAndSettle();
  }

  /// The same on the left.
  Future<void> tapLeft(String label) async {
    final button = find.byKey(ReviewDeck.leftKey);
    expect(find.descendant(of: button, matching: find.text(label)), findsOneWidget);
    await ensureVisible(button);
    await pumpAndSettle();
    await tap(button);
    await pumpAndSettle();
  }
}
