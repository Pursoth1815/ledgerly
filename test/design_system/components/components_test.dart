import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/design_system/components/loopd_button.dart';
import 'package:loopd/design_system/components/loopd_card.dart';
import 'package:loopd/design_system/components/loopd_card_stack.dart';
import 'package:loopd/design_system/components/loopd_check.dart';
import 'package:loopd/design_system/components/loopd_chip.dart';
import 'package:loopd/design_system/components/loopd_error_note.dart';
import 'package:loopd/design_system/components/loopd_pressable.dart';
import 'package:loopd/design_system/components/loopd_sheet.dart';
import 'package:loopd/design_system/components/loopd_switch.dart';
import 'package:loopd/design_system/components/loopd_throw.dart';
import 'package:loopd/design_system/loopd_colors.dart';
import 'package:loopd/design_system/loopd_spacing.dart';

import '../../support/loopd_test_app.dart';

void main() {
  group('LoopdSwitch', () {
    testWidgets('toggles, is labelled for screen readers and takes its colour when on', (tester) async {
      var value = false;
      await tester.pumpWidget(
        loopdTestApp(
          StatefulBuilder(
            builder: (context, setState) => LoopdSwitch(
              label: 'Dark theme',
              value: value,
              activeColor: context.colors.themeSwitch,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(LoopdSwitch)),
        matchesSemantics(
          label: 'Dark theme',
          hasToggledState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.byType(LoopdSwitch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      final track = tester.widget<AnimatedContainer>(
        find.descendant(of: find.byType(LoopdSwitch), matching: find.byType(AnimatedContainer)),
      );
      expect((track.decoration! as BoxDecoration).color, LoopdColors.dark.themeSwitch);
    });

    testWidgets('has a 44 px tall touch area', (tester) async {
      await tester.pumpWidget(loopdTestApp(LoopdSwitch(label: 'SMS', value: true, onChanged: (_) {})));
      expect(tester.getSize(find.byType(LoopdSwitch)).height, greaterThanOrEqualTo(LoopdSize.minTouch));
    });
  });

  group('LoopdCheck', () {
    testWidgets('ticks a task and reports it as checked', (tester) async {
      var done = false;
      await tester.pumpWidget(
        loopdTestApp(
          StatefulBuilder(
            builder: (context, setState) =>
                LoopdCheck(label: 'Call the bank', done: done, onChanged: (v) => setState(() => done = v)),
          ),
        ),
      );
      await tester.tap(find.byType(LoopdCheck));
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(
        tester.getSemantics(find.byType(LoopdCheck)),
        matchesSemantics(
          label: 'Call the bank',
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(tester.getSize(find.byType(LoopdCheck)), const Size.square(LoopdSize.minTouch));
    });

    testWidgets('settles at once when the phone asks to reduce motion', (tester) async {
      await tester.pumpWidget(
        loopdTestApp(LoopdCheck(label: 'Task', done: false, onChanged: (_) {}), reduceMotion: true),
      );
      await tester.pumpWidget(
        loopdTestApp(LoopdCheck(label: 'Task', done: true, onChanged: (_) {}), reduceMotion: true),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('a chip reports its selection and grows to a 44 px touch area', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      loopdTestApp(LoopdChip(label: 'Travel', dotColor: Colors.blue, selected: true, onTap: () => taps++)),
    );
    await tester.tap(find.text('Travel'));
    expect(taps, 1);
    expect(tester.getSize(find.byType(LoopdChip)).height, greaterThanOrEqualTo(LoopdSize.minTouch));
    expect(
      tester.getSemantics(find.byType(LoopdPressable)),
      matchesSemantics(
        label: 'Travel',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('a disabled button does nothing', (tester) async {
    await tester.pumpWidget(loopdTestApp(const SizedBox(width: 300, child: LoopdButton(label: 'Save', onTap: null))));
    await tester.tap(find.text('Save'), warnIfMissed: false);
    expect(
      tester.getSemantics(find.byType(LoopdPressable)),
      matchesSemantics(label: 'Save', isButton: true, hasEnabledState: true),
    );
  });

  testWidgets('the fan is one button over the card and the two behind it', (tester) async {
    var opened = false;
    const plain = BoxDecoration(color: Color(0xFF334155));
    await tester.pumpWidget(
      loopdTestApp(
        SizedBox(
          width: 360,
          child: LoopdCardStack(
            behind: const [plain, plain, plain],
            openLabel: 'Zomato. 4 waiting, open the Review Inbox',
            onOpen: () => opened = true,
            top: const LoopdCard(child: SizedBox(height: 80)),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Zomato. 4 waiting, open the Review Inbox'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LoopdCardStack), matching: find.byType(Positioned)),
      findsNWidgets(2),
      reason: 'never more than two behind',
    );
    await tester.tap(find.byType(LoopdCard));
    expect(opened, isTrue);
  });

  testWidgets('with nothing behind it is just the card, and still opens the list', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      loopdTestApp(LoopdCardStack(top: const Text('only'), openLabel: 'Open', onOpen: () => opened = true)),
    );
    expect(find.descendant(of: find.byType(LoopdCardStack), matching: find.byType(Stack)), findsNothing);
    await tester.tap(find.text('only'));
    expect(opened, isTrue);
  });

  group('a thrown row', () {
    /// Two rows; the action of the first says [works].
    Future<List<String>> pump(WidgetTester tester, {bool works = true}) async {
      final gone = <String>[];
      await tester.pumpWidget(
        loopdTestApp(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final name in ['one', 'two'])
                    if (!gone.contains(name))
                      LoopdThrow.row(
                        key: ValueKey(name),
                        onLeft: () async {
                          if (works) setState(() => gone.add(name));
                          return works;
                        },
                        child: SizedBox(height: 60, child: Center(child: Text(name))),
                      ),
                ],
              ),
            ),
          ),
        ),
      );
      return gone;
    }

    testWidgets('one slide to the left deletes it, and the next row is not thrown', (tester) async {
      final gone = await pump(tester);
      await tester.drag(find.text('one'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(gone, ['one']);
      expect(find.text('one'), findsNothing);
      expect(tester.getCenter(find.text('two')).dx, tester.getCenter(find.byType(Column)).dx);
    });

    testWidgets('a short slide, or one to the right, brings it back', (tester) async {
      final gone = await pump(tester);
      final place = tester.getCenter(find.text('one'));
      for (final way in const [Offset(-60, 0), Offset(250, 0)]) {
        await tester.drag(find.text('one'), way);
        await tester.pumpAndSettle();
        expect(gone, isEmpty);
        expect(tester.getCenter(find.text('one')), place);
      }
    });

    testWidgets('it comes back when it could not be deleted', (tester) async {
      await pump(tester, works: false);
      final place = tester.getCenter(find.text('one'));
      await tester.drag(find.text('one'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('one')), place);
      expect(tester.getSize(find.byType(LoopdThrow).first).height, 60);
    });

    testWidgets('a screen reader can delete it without a slide', (tester) async {
      final semantics = tester.ensureSemantics();
      final gone = await pump(tester);
      final node = tester.getSemantics(find.text('one'));
      tester.semantics.customAction(find.semantics.byLabel('one'), const CustomSemanticsAction(label: 'Delete'));
      expect(node.label, 'one');
      await tester.pumpAndSettle();
      expect(gone, ['one']);
      semantics.dispose();
    });
  });

  testWidgets('a sheet opens with one handle and its title', (tester) async {
    await tester.pumpWidget(
      loopdTestApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showLoopdSheet<void>(context: context, title: 'New task', builder: (_) => const Text('body')),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
    expect(find.byKey(LoopdSheet.handleKey), findsOneWidget);
  });

  testWidgets('a disabled button keeps its own colour, faded', (tester) async {
    await tester.pumpWidget(loopdTestApp(const SizedBox(width: 300, child: LoopdButton(label: 'Save', onTap: null))));
    final box = tester.widget<Container>(
      find.descendant(of: find.byType(LoopdButton), matching: find.byType(Container)),
    );
    expect((box.decoration! as BoxDecoration).color, LoopdColors.dark.money);
    final fade = tester.widget<Opacity>(find.descendant(of: find.byType(LoopdButton), matching: find.byType(Opacity)));
    expect(fade.opacity, 0.4);
  });

  testWidgets('an error note shows its message with an icon, in a bordered red box, and is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(loopdTestApp(const LoopdErrorNote('Primary already ends ••2210.')));
    expect(find.text('Primary already ends ••2210.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    final box = tester.widget<Container>(
      find.ancestor(of: find.byIcon(Icons.error_outline_rounded), matching: find.byType(Container)).first,
    );
    final decoration = box.decoration! as BoxDecoration;
    final c = tester.element(find.byType(LoopdErrorNote)).colors;
    expect(decoration.color, c.dangerTint);
    expect(decoration.border, isNotNull);
    expect(
      tester.getSemantics(find.text('Primary already ends ••2210.')),
      matchesSemantics(label: 'Primary already ends ••2210.', isLiveRegion: true),
    );
    semantics.dispose();
  });
}
