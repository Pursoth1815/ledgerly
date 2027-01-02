import 'dart:async';

import 'package:command_parser/command_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/app/shell/more_page.dart';
import 'package:loopd/core/capture_inbox/capture_inbox_engine.dart';
import 'package:loopd/core/capture_inbox/capture_types.dart';
import 'package:loopd/core/database/app_database.dart';
import 'package:loopd/core/ledger/ledger_engine.dart';
import 'package:loopd/core/ledger/ledger_types.dart';
import 'package:loopd/core/planner/notes_engine.dart';
import 'package:loopd/core/planner/tasks_engine.dart';
import 'package:loopd/core/platform/platform_api.g.dart';
import 'package:loopd/core/platform/voice.dart';
import 'package:loopd/core/travel/travel_engine.dart';
import 'package:loopd/core/travel/travel_types.dart';
import 'package:loopd/features/capture/capture.dart';
import 'package:loopd/features/capture/presentation/capture_sheet.dart';
import 'package:loopd/features/capture/presentation/voice_entry.dart';
import 'package:loopd/features/expenses/expenses.dart';
import 'package:loopd/features/review/presentation/review_deck.dart';
import 'package:loopd/features/review/presentation/review_parts.dart';
import 'package:loopd/features/review/review.dart';
import 'package:loopd/features/tickets/tickets.dart';

import '../../support/fake_share_api.dart';
import '../../support/pump_loopd_app.dart';

/// The listening screen (canvas 42a to 42h). Made-up names, accounts and
/// amounts.
void main() {
  /// What the speech app gives next, and the languages it was asked for.
  late List<Object?> answers;
  late List<String> asked;
  late int stops;

  BasicMessageChannel<Object?> channel(String name) =>
      BasicMessageChannel('dev.flutter.pigeon.loopd.VoiceApi.$name', VoiceApi.pigeonChannelCodec);

  setUp(() {
    answers = [];
    asked = [];
    stops = 0;
  });

  Future<AppDatabase> open(WidgetTester tester, {FakeShareApi? share, List<IncomingSms> sms = const []}) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockDecodedMessageHandler<Object?>(channel('listen'), (message) async {
      asked.add((message! as List<Object?>).single! as String);
      final answer = answers.removeAt(0);
      if (answer is Future<List<String>>) return [await answer];
      return answer is PlatformException ? [answer.code, answer.message, null] : [answer];
    });
    for (final name in ['stop', 'cancel']) {
      messenger.setMockDecodedMessageHandler<Object?>(channel(name), (_) async {
        if (name == 'stop') stops++;
        return [null];
      });
    }
    final database = await pumpLoopdApp(
      tester,
      share: share,
      seed: (database) async {
        final ledger = LedgerEngine(database);
        await ledger.ensureDefaults();
        await ledger.addAccount(
          kind: AccountKind.bank,
          name: 'Federal Primary',
          bankName: 'Federal Bank',
          last4: '208',
          makeDefault: true,
          bankCode: 'FEDBNK',
        );
        if (sms.isEmpty) return;
        await ledger.addAccount(kind: AccountKind.creditCard, name: 'Kiwi', bankCode: 'YESBNK', last4: '4417');
        await CaptureInboxEngine(database, ledger).ingest(sms);
      },
    );
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    return database;
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    // App lock's wait after another app's screen.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  Future<List<SpendingEntry>> spent(AppDatabase database) async =>
      (await LedgerEngine(database).spending(DateTime(2000), DateTime(2100))).entries;

  testWidgets('a spoken expense is shown, and saved only by Save, with Undo', (tester) async {
    answers = [
      ['spent 250 on lunch yesterday'],
    ];
    final database = await open(tester);
    expect(asked, ['ta-IN'], reason: 'Tamil first');
    expect(find.text('₹250'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Yesterday, 10:00 am'), findsOneWidget);
    expect(find.text('UPI, Federal Primary'), findsOneWidget);
    expect(await spent(database), isEmpty, reason: 'nothing is saved yet');

    await press(tester, 'Save');
    expect(find.byType(VoiceScreen), findsNothing);
    final entry = (await spent(database)).single;
    expect((entry.amountPaise, entry.categoryId, entry.occurredAt.toLocal().hour), (25000, 'category-food', 10));
    expect(find.textContaining('Saved ₹250'), findsOneWidget);
    await press(tester, 'Undo');
    expect(await spent(database), isEmpty);
  });

  testWidgets('words show while listening; Stop ends it', (tester) async {
    final heard = Completer<List<String>>();
    answers = [heard.future];
    await open(tester);
    expect(find.text('Listening'), findsOneWidget);
    Voice.instance.onWords('note buy bulbs');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.bySemanticsLabel('note buy bulbs'), findsOneWidget);
    expect(find.byType(ReadingChip), findsOneWidget, reason: 'understood while you speak');
    Voice.instance.onWords('spent 250 on lunch');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('₹250'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.bySemanticsLabel('Save'), findsNothing, reason: 'it is still listening');
    await tester.tap(find.byKey(VoiceScreen.stopKey));
    expect(stops, 1);
    heard.complete(['note buy bulbs']);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('buy bulbs'), findsOneWidget);
    Voice.instance.onWords('');
  });

  testWidgets('closed while it listens, what is heard after that is left', (tester) async {
    final heard = Completer<List<String>>();
    answers = [heard.future];
    await open(tester);
    await press(tester, 'Close');
    heard.complete(['add 250 for lunch']);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Save'), findsNothing);
  });

  testWidgets('a note and a task are saved too', (tester) async {
    answers = [
      ['note buy bulbs'],
      ['task call plumber 6pm'],
    ];
    final database = await open(tester);
    await press(tester, 'Save');
    expect((await NotesEngine(database).notes()).single.body, 'buy bulbs');
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    await press(tester, 'Save');
    final task = (await TasksEngine(database).tasks()).single;
    expect((task.title, task.minute), ('Call plumber', 18 * 60));
    expect(task.remind, isNotNull, reason: 'a time turns on the reminder, as in the form');
    await tester.pump(const Duration(seconds: 5));
  });

  for (final line in ['Tatkal ticket podanum naalaiku', 'தட்கல் டிக்கெட் போடணும் நாளைக்கு']) {
    testWidgets('"$line" plans the ticket, with Undo', (tester) async {
      answers = [
        [line],
      ];
      final database = await open(tester);
      expect(find.text('Tatkal ticket'), findsOneWidget);
      expect(find.text('Tatkal · Non-AC'), findsOneWidget);
      final travel = TravelEngine(database);
      expect(await travel.trips(), isEmpty, reason: 'nothing is saved yet');
      await press(tester, 'Save');
      final trip = (await travel.trips()).single;
      expect((trip.planned, trip.quota, trip.tatkalClass), (true, TripQuota.tatkal, TatkalClass.nonAc));
      expect(trip.remindMinute, 10 * 60 + 50, reason: 'ten minutes before it opens');
      expect(trip.date.difference(trip.bookBy!).inDays, 1, reason: 'booked the day before travel');
      await press(tester, 'Undo');
      expect(await travel.trips(), isEmpty);
    });
  }

  testWidgets('a Tatkal ticket without a day asks for it, and Edit opens the form filled in', (tester) async {
    answers = [
      ['AC tatkal ticket podanum Chennai to Madurai'],
      ['tomorrow'],
    ];
    await open(tester);
    expect(find.text('Say the day to book.'), findsOneWidget);
    expect(find.bySemanticsLabel('Save'), findsNothing);
    await press(tester, 'Say the rest');
    expect(find.text('CHENNAI → MADURAI'), findsOneWidget);
    expect(find.bySemanticsLabel('Save'), findsOneWidget);
    await press(tester, 'Edit');
    expect(find.text('Plan a trip'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(TripSheet.fromKey)).controller!.text, 'CHENNAI');
    expect(find.text('9:50 am ›'), findsOneWidget, reason: 'ten minutes before AC opens');
  });

  testWidgets('two amounts heard: you pick one', (tester) async {
    answers = [
      ['lent 5000 to Arun for bike repair', 'lent 52 to Arun for bike repair', 'lent 5000 to Arun for bike repairs'],
    ];
    final database = await open(tester);
    expect(find.text('Which amount?'), findsOneWidget);
    expect(find.text('It was heard two ways.'), findsOneWidget);
    await tester.tap(find.text('₹5,000'));
    await tester.pumpAndSettle();
    expect(find.text('Lent to Arun'), findsOneWidget);
    expect(find.text('Bike repair'), findsOneWidget);
    await press(tester, 'Save');
    expect((await LedgerEngine(database).lending()).owedPaise, 500000);
  });

  testWidgets('with something missing there is no Save: Edit opens the form', (tester) async {
    answers = [
      ['spent 250'],
    ];
    final database = await open(tester);
    expect(find.text('Pick a category.'), findsOneWidget);
    expect(find.bySemanticsLabel('Save'), findsNothing);
    await press(tester, 'Edit');
    expect(find.byType(ExpenseSheet), findsOneWidget);
    expect(await spent(database), isEmpty);
  });

  testWidgets('what is missing is said alone; the rest stays', (tester) async {
    answers = [
      ['I gave 250 to Arun'],
      <String>[],
      ['emergency'],
    ];
    final database = await open(tester);
    expect(find.text('Say what it was for.'), findsOneWidget);
    await press(tester, 'Say the rest');
    expect(find.text('₹250'), findsOneWidget, reason: 'nothing said: the entry is still there');
    await press(tester, 'Say the rest');
    expect(find.text('Lent to Arun'), findsOneWidget);
    expect(find.text('Emergency'), findsOneWidget);
    await press(tester, 'Save');
    expect((await LedgerEngine(database).lending()).owedPaise, 25000);
  });

  testWidgets('while the rest is said, the entry shows', (tester) async {
    final rest = Completer<List<String>>();
    answers = [
      ['I gave 250 to Arun'],
      rest.future,
    ];
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Say the rest'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Say what it was for.'), findsOneWidget);
    expect(find.text('₹250'), findsOneWidget);
    Voice.instance.onWords('emergency');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Emergency'), findsOneWidget, reason: 'understood with the rest');
    rest.complete(['emergency']);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Save'), findsOneWidget);
    Voice.instance.onWords('');
  });

  testWidgets('"open dues" opens Dues', (tester) async {
    answers = [
      ['open dues'],
    ];
    await open(tester);
    expect(find.byType(VoiceScreen), findsNothing);
    final money = tester.widget<LoopdTabBar>(find.byType(LoopdTabBar)).currentIndex;
    expect(money, 1);
    expect(ProviderScope.containerOf(tester.element(find.byType(LoopdTabBar))).read(moneyShowsLendingProvider), isTrue);
  });

  testWidgets('"open maps" opens that app, or says there is none', (tester) async {
    answers = [
      ['open maps'],
      ['open Spotify'],
    ];
    final share = FakeShareApi();
    await open(tester, share: share);
    expect(share.startedApps, ['maps']);
    expect(find.byType(VoiceScreen), findsNothing);
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    expect(share.startedApps, ['maps']);
    expect(find.text('No page or app by that name'), findsOneWidget);
    expect(find.text('“open Spotify”'), findsOneWidget);
  });

  testWidgets('each page opens by its name, in Tamil too', (tester) async {
    answers = [
      ['ஸ்பெண்ட் ட்ரெண்ட்ஸ் ஓபன் பண்ணு'],
    ];
    await open(tester);
    expect(find.byType(VoiceScreen), findsNothing);
    expect(find.byType(SpendingTrendsPage), findsOneWidget);
    // App lock's wait after another app's screen.
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('a misheard page opens when no app has that name', (tester) async {
    answers = [
      ['ஓபன் பண்ணு', 'லென்ட் ஓபன் பண்ணு'],
      ['நூல் ஓபன் பண்ணு'],
    ];
    await open(tester);
    expect(tester.widget<LoopdTabBar>(find.byType(LoopdTabBar)).currentIndex, 1, reason: 'Dues, from the second guess');
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    expect(find.byType(MorePage), findsOneWidget);
  });

  testWidgets('a question is answered in place, and choices go to the cards', (tester) async {
    answers = [
      ['who owes me'],
      ['dosa or biryani'],
    ];
    await open(tester);
    expect(find.text('Nobody owes you'), findsOneWidget);
    await press(tester, 'Ask something else');
    expect(find.byType(VoiceScreen), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'dosa or biryani');
  });

  testWidgets('when it can’t: nothing heard, no internet, not clear', (tester) async {
    answers = [
      <String>[],
      PlatformException(code: 'no_internet', message: 'x'),
      ['hmm hello there'],
    ];
    await open(tester);
    expect(find.text('Didn’t catch that'), findsOneWidget);
    await press(tester, 'Say it again');
    expect(find.text('No internet'), findsOneWidget);
    expect(find.bySemanticsLabel('Say it again'), findsNothing);
    await press(tester, 'Speak in English');
    expect(asked, ['ta-IN', 'ta-IN', 'en-IN']);
    expect(find.text('Not sure what that is'), findsOneWidget);
    await press(tester, 'Type it');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'hmm hello there');
  });

  testWidgets('the language is kept for the next time', (tester) async {
    answers = [<String>[], <String>[], <String>[]];
    await open(tester);
    await press(tester, 'Speak in English');
    await press(tester, 'Close');
    await tester.tap(find.byKey(LoopdTabBar.micKey));
    await tester.pumpAndSettle();
    expect(asked.last, 'en-IN');
  });

  testWidgets('it fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    answers = [
      ['spent 250 on lunch'],
      ['lent 5000 to Arun', 'lent 52 to Arun'],
      <String>[],
    ];
    await open(tester);
    await press(tester, 'Say it again');
    expect(find.text('Which amount?'), findsOneWidget);
    await press(tester, 'Neither, say it again');
    expect(tester.takeException(), isNull);
  });

  test('another reading asks only about money, and only when the amount differs', () {
    const words = CommandWords();
    final now = DateTime(2026, 11, 15);
    List<String> lines(List<String> readings) => heardLines(readings, words, now: now);
    expect(lines([]), isEmpty);
    expect(lines(['spent 250 on tea', 'spent 250 on tee']), ['spent 250 on tea']);
    expect(lines(['spent 250 on tea', 'spent 50 on tea']), ['spent 250 on tea', 'spent 50 on tea']);
    expect(lines(['note gate code 4471', 'spent 4471 on gate']), ['note gate code 4471']);
    expect(lines(['hmm', 'spent 50 on tea']), ['spent 50 on tea'], reason: 'the one that makes sense');
  });

  /// What the owner's phone wrote for lines said by a computer's voice (1 Jan
  /// 2027): each with its guesses, the best first. Made-up names and amounts.
  test('of two guesses at a trip, the one with its day is used', () {
    const day = '10ஆம் தேதி மதுரைக்கு ஜெனரல் டிக்கெட் போடணும்';
    final readings = ['பத்தாம் தேதி மதுரைக்கு ஜெனரல் டிக்கெட் போடணும்', day];
    expect(heardLines(readings, const CommandWords(), now: DateTime(2027, 1, 1, 9)), [day]);
  });

  test('the guess that makes sense is used', () {
    final now = DateTime(2026, 11, 15);
    const words = CommandWords(
      categories: [
        KnownCategory(id: 'fuel', name: 'Fuel'),
        KnownCategory(id: 'food', name: 'Food'),
      ],
      people: [KnownPerson(id: 'arun', name: 'Arun', owedPaise: 0)],
    );
    final heard = <(List<String>, Object)>[
      (['ஓபன் ஸ்கிரீன் டைம்', 'ஓப்பன் ஸ்கிரீன் டைம்'], LoopdPage.screenTime),
      (['ஐயன்டா உள்ள போ', 'அய்யன்டா உள்ள போ', 'அய்யனார் உள்ள போ'], LoopdPage.agenda),
      (['ஜூஸ் ஓபன் பண்ணு', 'ஓப்பன் பண்ணு', 'ஷுஸ் ஓப்பன் பண்ணு'], LoopdPage.shows),
      (['பிரண்ட்ஸ் ஓப்பன் பண்ணு', 'ஓபன் பண்ணு'], LoopdPage.trends),
      (['டியூஸ் ஓபன் பண்ணு', 'டியுஸ் ஓபன் பண்ணு'], LoopdPage.dues),
      (['பால் ஓபன் பண்ணு', 'ஓபன் பண்ணு'], LoopdPage.vault),
      (['டிக்கெட் காட்டு', 'டிக்கெட்ஸ் காட்டு'], LoopdPage.tickets),
      (['மணி ஓப்பன் பண்ணு'], LoopdPage.money),
      (['open land'], LoopdPage.dues),
      (['open mode', 'open'], LoopdPage.more),
      (['open world'], LoopdPage.vault),
      (['open spending trains in money time', 'open spending trains in money tab'], LoopdPage.trends),
      (['எவ்வளவு நோட்ஸ் இருக்கு நம்ம கிட்ட'], const SummaryQuestion(Summary.notes)),
      (['நூடுல்ஸ் கம்மிங் எல்லோ இருக்கு', 'நூடுல்ஸ் எவ்வளவு இருக்கு'], const SummaryQuestion(Summary.notes)),
      (['ரிவியூல என்ன இருக்கு'], const SummaryQuestion(Summary.toReview)),
      (['ஏற்றனை டாஸ் பெண்டிங் இருக்கு', 'பெண்டிங் இருக்கு'], const TasksTodayQuestion()),
      (['அடுத்த ட்ரீட் எப்போ', 'அடுத்த ட்ரில் எப்போ'], const NextTripQuestion()),
      (['அயன் டா காட்டு', 'அய்யன்டா காட்டு'], LoopdPage.agenda),
      (
        [
          'பெயிண்டிங் ட்ரின்ஸ காட்டு',
          'ஸ்பெண்டிங் ட்ரின்ஸ காட்டு',
          'பெயிண்டிங் ட்ரின்ஸ்க்கு காட்டு',
          'பெயிண்டிங் ட்ரின்ஸ்கார்டு',
        ],
        LoopdPage.trends,
      ),
      (['open the walk', 'open the wall'], LoopdPage.vault),
      (['how many task are pending'], const TasksTodayQuestion()),
      (['how much is my screen time'], const ScreenTimeQuestion()),
      (['biryani aur dosa', 'biryani aur Dausa'], const ChoiceCommand(['Biryani', 'Dosa'])),
      (['should I eat biryani aur dosa'], const ChoiceCommand(['Eat biryani', 'Dosa'])),
      (['பிரியாணி தோசையா', 'பிரியாணியா தோசையா'], const ChoiceCommand(['Biryani', 'Dosa'])),
      (
        ['length 500 to Arun for petrol'],
        const LoanCommand(amountPaise: 50000, name: 'Arun', personId: 'arun', about: 'Petrol'),
      ),
    ];
    for (final (readings, expected) in heard) {
      final line = heardLines(readings, words, now: now).single;
      final command = parseCommand(line, words, now: now);
      expect(command is OpenCommand ? command.page : command, expected, reason: readings.first);
    }
    // "250 to" is heard as 252, and "250 on" as 251: nothing to ask.
    String only(List<String> readings) => heardLines(readings, words, now: now).single;
    expect(only(['Island 252 Ravi for lunch', 'Island and 250 to Ravi for lunch']), 'Island and 250 to Ravi for lunch');
    expect(only(['lent 300 to Arun for petrol', 'lent 3002 Arun for petrol']), 'lent 300 to Arun for petrol');
    expect(only(['spend 250 on lunch', 'spend 251 lunch']), 'spend 250 on lunch');
  });

  group('review by voice (42e, 42f)', () {
    IncomingSms card(String amount, String shop, int day) => IncomingSms(
      address: 'AX-YESBNK-S',
      body: 'INR $amount spent on YES BANK Card X4417 @UPI_$shop $day-11-2026 10:39:21 am.',
      receivedAt: DateTime(2026, 11, day, 10, 40),
    );
    final sms = [card('250.00', 'STAR BAKERY', 14), card('250.00', 'KUMAR STORES', 13), card('500.00', 'SWIGGY', 12)];

    Future<List<InboxItem>> left(AppDatabase database) async =>
        (await CaptureInboxEngine(database, LedgerEngine(database)).view()).items;

    /// The card is seen in front, and then goes.
    Future<void> watch(WidgetTester tester) async {
      expect(find.byType(VoiceScreen), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('one clear match is saved on the Review Inbox, and Undo keeps it there', (tester) async {
      answers = [
        ['500 ரூபாய் அக்செப்ட் பண்ணு'],
      ];
      final database = await open(tester, sms: sms);
      expect(find.byType(ReviewInboxScreen), findsOneWidget);
      expect(tester.widget<InboxItemCard>(find.byType(InboxItemCard)).item.amountPaise, 50000);
      await watch(tester);
      expect((await spent(database)).single.amountPaise, 50000);
      expect(await left(database), hasLength(2));
      await press(tester, 'Undo');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(await spent(database), isEmpty, reason: 'it does not go a second time');
      expect(await left(database), hasLength(3));
    });

    testWidgets('"clear it" after the question deletes all, and one Undo brings all back', (tester) async {
      answers = [
        ['is there anything in review please clear it'],
      ];
      final moneyIn = IncomingSms(
        address: 'AX-FEDBNK-S',
        body: 'Rs 45.00 credited to your A/c XX208 on 14-11-2026. -Federal Bank',
        receivedAt: DateTime(2026, 11, 14, 11),
      );
      final database = await open(tester, sms: [...sms, moneyIn]);
      expect(find.byType(VoiceScreen), findsNothing);
      expect(find.text('Cleared 4 from Review'), findsOneWidget);
      expect(await left(database), isEmpty);
      expect(await spent(database), isEmpty);
      await press(tester, 'Undo');
      expect(await left(database), hasLength(4));
    });

    testWidgets('clearing with nothing there says so', (tester) async {
      answers = [
        ['clear pending review'],
      ];
      await open(tester);
      expect(find.text('Nothing is waiting for review'), findsOneWidget);
      // App lock's wait after another app's screen.
      await tester.pump(const Duration(milliseconds: 600));
    });

    testWidgets('money that came in has no slide, and still goes by voice', (tester) async {
      answers = [
        ['delete the 45 payment'],
      ];
      final database = await open(
        tester,
        sms: [
          IncomingSms(
            address: 'AX-FEDBNK-S',
            body: 'Rs 45.00 credited to your A/c XX208 on 14-11-2026 by Arun. -Federal Bank',
            receivedAt: DateTime(2026, 11, 14, 11),
          ),
        ],
      );
      await watch(tester);
      expect(await left(database), isEmpty);
    });

    testWidgets('the last card: Undo brings it back, and it stays', (tester) async {
      answers = [
        ['delete it in review'],
      ];
      final database = await open(tester, sms: [sms.first]);
      await watch(tester);
      expect(await left(database), isEmpty);
      expect(await spent(database), isEmpty);
      await press(tester, 'Undo');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(await left(database), hasLength(1));
      expect(find.byType(ReviewDeck), findsOneWidget);
    });

    testWidgets('two matches are shown, and only the tapped one goes', (tester) async {
      answers = [
        ['delete the 250 payment'],
      ];
      final database = await open(tester, sms: sms);
      expect(find.text('Delete which one?'), findsOneWidget);
      expect(await left(database), hasLength(3));
      await tester.tap(find.bySemanticsLabel(RegExp('^Delete, kumar stores', caseSensitive: false)));
      await tester.pumpAndSettle();
      await watch(tester);
      expect([for (final item in await left(database)) item.payee?.toLowerCase()], ['star bakery', 'swiggy']);
      expect(await spent(database), isEmpty);
    });

    testWidgets('a card that needs a look opens, and nothing is saved', (tester) async {
      answers = [
        ['accept the shoe shop payment'],
      ];
      final database = await open(
        tester,
        sms: [
          IncomingSms(
            address: 'AX-YESBNK-S',
            body: 'INR 1,499.00 spent on YES BANK Card X9021 @UPI_SHOE SHOP 11-11-2026 06:00:00 pm.',
            receivedAt: DateTime(2026, 11, 11, 18, 1),
          ),
        ],
      );
      await watch(tester);
      expect(find.byType(ExpenseSheet), findsOneWidget);
      expect(await spent(database), isEmpty);
      expect(await left(database), hasLength(1));
    });

    testWidgets('a card bill is accepted as not spending', (tester) async {
      answers = [
        ['card bill accept pannu'],
      ];
      final database = await open(
        tester,
        sms: [
          ...sms,
          IncomingSms(
            address: 'AX-YESBNK-S',
            body: 'Payment of INR 6,500.00 has been received on your YES BANK Credit Card X4417 on 14-11-2026. Thank you.',
            receivedAt: DateTime(2026, 11, 14, 17, 10),
          ),
        ],
      );
      await watch(tester);
      expect(find.text('Card bill ₹6,500 accepted'), findsOneWidget);
      expect(await left(database), hasLength(3));
      expect(await spent(database), isEmpty);
    });

    testWidgets('nothing that fits says so, and opens the Review Inbox', (tester) async {
      answers = [
        ['கார்பில் அக்சப்ட் பண்ணு'],
      ];
      await open(tester, sms: sms);
      expect(find.text('Nothing to accept'), findsOneWidget);
      expect(find.text('No card bill is waiting in the Review Inbox.'), findsOneWidget);
      await press(tester, 'Open the Review Inbox');
      expect(find.byType(ReviewInboxScreen), findsOneWidget);
    });
  });
}
