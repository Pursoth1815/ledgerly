import 'package:command_parser/command_parser.dart';
import 'package:test/test.dart';

import 'fixtures.dart' as fixtures;

/// Tickets to book, by voice (owner, 1 Jan 2027). Friday 1 Jan 2027.
void main() {
  final now = DateTime(2027, 1, 1, 9);
  DateTime jan(int day) => DateTime(2027, 1, day);
  Command? read(String line) => parseCommand(line, fixtures.words, now: now);

  // For Tatkal the day said is the one to book on.
  TripCommand tatkal(int? book, {bool ac = false, String? from, String? to}) =>
      TripCommand(tatkal: true, ac: ac, from: from, to: to, day: book == null ? null : jan(book + 1));
  TripCommand train(int? day, {String? from, String? to}) =>
      TripCommand(from: from, to: to, day: day == null ? null : jan(day));
  TripCommand bus(int? day, {String? from, String? to}) =>
      TripCommand(bus: true, from: from, to: to, day: day == null ? null : jan(day));

  for (final (line, expected) in <(String, TripCommand)>[
    ('Tatkal ticket podanum naalaiku', tatkal(2)),
    ('naalaiku tatkal ticket podanum', tatkal(2)),
    ('nalaikku thatkal ticket book pannanum', tatkal(2)),
    ('taktal ticket podanum nalaiku', tatkal(2)),
    ('tata call ticket podanum tomorrow', tatkal(2)),
    ('Tatkal ticket naalanniku', tatkal(3)),
    ('book Tatkal today', tatkal(1)),
    ('Tatkal ticket podanum', tatkal(null)),
    ('book Tatkal ticket tomorrow.', tatkal(2)),
    ('I need to book a Tatkal ticket on Monday to Coimbatore', tatkal(4, to: 'Coimbatore')),
    ('book AC Tatkal ticket tomorrow from Chennai to Madurai', tatkal(2, ac: true, from: 'Chennai', to: 'Madurai')),
    ('3 AC tatkal Chennai to Salem tomorrow', tatkal(2, ac: true, from: 'Chennai', to: 'Salem')),
    ('non AC tatkal to Salem tomorrow', tatkal(2, to: 'Salem')),
    ('Tatkal tomorrow sleeper class Chennai to Salem', tatkal(2, from: 'Chennai', to: 'Salem')),
    ('tatkal tomorrow Chennai Madurai', tatkal(2, from: 'Chennai', to: 'Madurai')),
    ('Madurai tatkal tomorrow at 10 am', tatkal(2, to: 'Madurai')),
    ('naalaiku Maduraikku tatkal podanum', tatkal(2, to: 'Madurai')),
    ('chennai la irundhu madurai ku tatkal podanum naalaiku', tatkal(2, from: 'Chennai', to: 'Madurai')),
    // As the speech app wrote them on the owner's phone (1 Jan 2027).
    ('tatkal ticket paudhe Nam naleku', tatkal(2)),
    ('tomorrow tatkal ticket for dinner', tatkal(2)),
    ('nalik Utkal ticket book PAN anum', tatkal(2)),
    ('Mukesh Ji tatkal ticket tomorrow from Chennai to Madhurai', tatkal(2, from: 'Chennai', to: 'Madurai')),
    ('தக்கல் டிக்கெட் போடணும் நாளைக்கு', tatkal(2)),
    ('தற்கால் டிக்கெட் புக் பண்ணனும் நாளைக்கு', tatkal(2)),
    ('சகால் டிக்கெட் புக் பண்ணனும் நாளைக்கு', tatkal(2)),
    ('நாளைக்கு சென்னையில் இருந்து மதுரைக்கு தட்கல் டிக்கெட் போடணும்', tatkal(2, from: 'Chennai', to: 'Madurai')),
    ('திங்கட்கிழமை கோயம்புத்தூர் ஏசி தக்கல் டிக்கெட் புக் பண்ணனும்', tatkal(4, ac: true, to: 'Coimbatore')),
    ('வெள்ளிக்கிழமை சேலத்திற்கு ட்ரெயின் டிக்கெட் போடணும்', train(8, to: 'Salem')),
    ('10ஆம் தேதி மதுரைக்கு ஜெனரல் டிக்கெட் போடணும்', train(10, to: 'Madurai')),
    ('நாளன்னைக்கு ஸ்லீப்பர் தட்கல் சென்னை டு மதுரை', tatkal(3, from: 'Chennai', to: 'Madurai')),
    ('எங்களுக்கு மதுரைக்கு ட்ரெயின் டிக்கெட் புக் பண்ணனும்', train(null, to: 'Madurai')),
    ('general ticket to Salem on Friday', train(8, to: 'Salem')),
    ('plan a train to Madurai on 10th January', train(10, to: 'Madurai')),
    ('book 2 train tickets Chennai to New Delhi on 15 Jan', train(15, from: 'Chennai', to: 'New Delhi')),
    ('book a bus ticket to Trichy on Sunday', bus(3, to: 'Trichy')),
    ('plan a trip to Ooty tomorrow', train(2, to: 'Ooty')),
    ('book a ticket tomorrow', train(2)),
    // Tamil.
    ('தட்கல் டிக்கெட் போடணும் நாளைக்கு', tatkal(2)),
    ('நாளைக்கு தட்கல் டிக்கெட் போடணும்', tatkal(2)),
    ('நாளைக்கு தட்கல் டிக்கெட் போடனும்', tatkal(2)),
    ('தத்கால் டிக்கெட் புக் பண்ணணும் நாளைக்கு', tatkal(2)),
    ('தட் கல் டிக்கெட் போடணும் நாளைக்கு', tatkal(2)),
    ('tatkal டிக்கெட் போடணும் நாளைக்கு', tatkal(2)),
    ('நாளன்னைக்கு தட்கல் போடணும்', tatkal(3)),
    ('தட்கல் டிக்கெட் போடணும்', tatkal(null)),
    ('நாளைக்கு சென்னையிலிருந்து மதுரைக்கு தட்கல் டிக்கெட் போடணும்', tatkal(2, from: 'Chennai', to: 'Madurai')),
    ('சென்னை டு மதுரை ஸ்லீப்பர் தட்கல் நாளைக்கு', tatkal(2, from: 'Chennai', to: 'Madurai')),
    ('திங்கட்கிழமை கோயம்புத்தூருக்கு ஏசி தட்கல் டிக்கெட் புக் பண்ணணும்', tatkal(4, ac: true, to: 'Coimbatore')),
    ('வெள்ளிக்கிழமை சேலத்துக்கு ட்ரெயின் டிக்கெட் போடணும்', train(8, to: 'Salem')),
    ('சேலத்துல இருந்து சென்னைக்கு ட்ரெயின் டிக்கெட் புக் பண்ணு நாளைக்கு', train(2, from: 'Salem', to: 'Chennai')),
    ('ஞாயிற்றுக்கிழமை திருச்சிக்கு பஸ் டிக்கெட் புக் பண்ணணும்', bus(3, to: 'Trichy')),
    ('10 தேதி மதுரைக்கு ஜெனரல் டிக்கெட் போடணும்', train(10, to: 'Madurai')),
  ]) {
    test(line, () => expect(read(line), expected));
  }

  // These keep what they meant before.
  for (final (line, matches) in <(String, Matcher)>[
    ('spent 500 on train ticket', isA<ExpenseCommand>()),
    ('bus ticket 60', isA<ExpenseCommand>()),
    ('tatkal ticket 1200', isA<ExpenseCommand>()),
    ('ட்ரெயின் டிக்கெட் 500', isA<ExpenseCommand>()),
    ('பஸ் டிக்கெட்டுக்கு 60 ரூபாய் போட்டேன்', isA<ExpenseCommand>()),
    ('remind me to book tatkal tomorrow', isA<TaskCommand>()),
    ('todo book tickets next friday', isA<TaskCommand>()),
    ('note tatkal opens at 11', isA<NoteCommand>()),
    ('open tickets', isA<OpenCommand>()),
    ('டிக்கெட் ஓபன் பண்ணு', isA<OpenCommand>()),
    ('when is my next trip', isA<NextTripQuestion>()),
    ('accept the train ticket', isA<ReviewCommand>()),
    ('ட்ரெயின் டிக்கெட் அக்செப்ட் பண்ணு', isA<ReviewCommand>()),
    ('book movie ticket tomorrow', isNot(isA<TripCommand>())),
    ('tatkal ticket booked', isNot(isA<TripCommand>())),
    ('தக்காளி 40', isA<ExpenseCommand>()),
    ('book tickets for amma', isNot(isA<TripCommand>())),
  ]) {
    test('$line stays as it was', () => expect(read(line), matches));
  }
}
