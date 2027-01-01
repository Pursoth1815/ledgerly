import 'package:command_parser/command_parser.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

/// Review by voice (canvas 42e and 42f; owner, 1 Jan 2027). The Tamil and most
/// of the English lines are as the owner's phone wrote them. Made-up names.
void main() {
  const waiting = [
    WaitingCard(
      id: 'bakery',
      words: 'Star Bakery upi Federal Primary',
      amountPaise: 25000,
      categoryId: 'category-snacks',
    ),
    WaitingCard(
      id: 'kumar',
      words: 'Kumar Stores card Kiwi YES Bank',
      amountPaise: 25000,
      categoryId: 'category-groceries',
    ),
    WaitingCard(id: 'swiggy', words: 'Swiggy upi HDFC Savings', amountPaise: 50000, categoryId: 'category-food'),
    WaitingCard(
      id: 'pump',
      words: 'Lakshmi Agencies upi Federal Primary',
      amountPaise: 90050,
      categoryId: 'category-fuel',
    ),
    WaitingCard(id: 'bill', words: 'card bill Kiwi YES Bank', amountPaise: 650000),
    WaitingCard(id: 'train', words: 'train ticket Chennai Madurai'),
  ];

  /// "+" accepts and "-" deletes; "?" asks which one of them.
  String? told(List<String> readings) {
    final said = [for (final line in readings) parseCommand(line, words, now: now)];
    if (said.first is! ReviewCommand) return null;
    final (:cards, :sure) = cardsSaid(said.whereType<ReviewCommand>().toList(), waiting);
    final sign = (said.first! as ReviewCommand).accept ? '+' : '-';
    return '$sign${sure ? '' : '?'}${cards.map((card) => card.id).join(' ')}';
  }

  for (final (line, all) in const [
    ('is there anything in review please clear it', true),
    ('is there anything in review pls clear it', true),
    ('clear pending review', true),
    ('clear all interview', true),
    ('clear review', true),
    ('clear it', true),
    ('clear all', true),
    ('delete all in review', true),
    ('review clear Pannu', true),
    ('ரிவியூ கிளியர் பண்ணு', true),
    ('பெயிண்டிங் ரிவ்யூ எல்லாம் கிளியர் பண்ணு', true),
    ('ரிவ்யூல இருக்கிறது எல்லாம் டெலிட் பண்ணு', true),
    ('ரிவியூல ஏதாவது இருந்தா கிளியர் பண்ணிடு', true),
    ('எல்லாத்தையும் கிளியர் பண்ணு', true),
    // One of them, or none.
    ('clear the last one', false),
    ('clear the 500 payment', false),
    ('delete it', false),
    ('accept all in review', false),
    ('is there anything to clear in review', null),
    ('is the review clear', null),
    ('is there anything in review', null),
    ("don't clear the review", null),
    ('clear all my notes', null),
    ('நெட் பில் 500 கிளியர் பண்ணிட்டேன்', null),
  ]) {
    test('all of them: $line', () {
      final said = parseCommand(line, words, now: now);
      expect(said is ReviewCommand ? said.all : null, all);
    });
  }

  for (final (readings, expected) in <(List<String>, String?)>[
    (['கார்பில் அக்சப்ட் பண்ணு', 'கார்பில் அக்சைடு பண்ணு'], '+bill'),
    (['ரிவ்யூல கார்ட் பில் இருக்கு அத அக்செப்ட் பண்ணிடு'], '+bill'),
    (['ரிவ்யூல card bill இருக்கு, accept பண்ணிடு'], '+bill'),
    (['250 ரூபாய் அக்செப்ட் பண்ணு', '250 ரூபாய் அக்சைட் பண்ணு'], '+?bakery kumar'),
    (['ரிவ்யூல இருக்கேன் குமார் டெலிட் பண்ணு', 'ரிவ்யூல இருக்கேன் குமார் ஸ்டோர் டெலிட் பண்ணு'], '-kumar'),
    (['500 ரூபாய் டெலிட் பண்ணிடு', '500 டெலிட் பண்ணிடு'], '-swiggy'),
    (['ட்ரெயின் டிக்கெட் அக்செப்ட் பண்ணு', 'ட்ரெயின் டிக்கெட் பண்ணு'], '+train'),
    (['பெட்ரோல் பேமெண்ட் கண்டவான் பண்ணு', 'பெட்ரோல் பேமெண்ட் கண்ட பார்ம் பண்ணு'], '+pump'),
    (['பெட்ரோல் பேமெண்ட் கண்ட பார்ம் பண்ணு'], '+pump'),
    (['ஸ்விக்கி பேமெண்ட் சேவ் பண்ணு'], '+swiggy'),
    (['விக்கி பேமெண்ட் சேவ் பண்ணு', 'விக்கி பேமெண்ட் சே பண்ணு'], '+swiggy'),
    // Close, but it could be another name: shown to tap.
    (['accept the payment at Kumaran'], '+?kumar'),
    // Names nothing: all of them, to tap.
    (['ரிவ்யூல இருக்குறது ஓகே பண்ணு'], '+?bakery kumar swiggy pump bill train'),
    (['அஞ்சல் பேமென்ட் வேண்டாம் டெலிட் பண்ணு'], '-?'),
    (['accept the card bill'], '+bill'),
    (['review la card bill accept pannidu'], '+bill'),
    (['card bill accept'], '+bill'),
    (['reject the call Bill', 'reject the call', 'reject the'], '-bill'),
    (
      ['accept the payment at Kumar stories', 'accept the payment at Kumar storage', 'accept the payment stories'],
      '+kumar',
    ),
    (['accept 20 rupees', 'accept 2150', 'accept 500 rupees'], '+?swiggy'),
    (['except 250 rupees at Star Bakery', 'accept 250 rupees at Star Bakery'], '+bakery'),
    (['delete the 500 payment'], '-swiggy'),
    (['delete swiggy from review', 'from review'], '-swiggy'),
    (['confirm the train ticket', 'inform the train ticket'], '+train'),
    (['approve the 900 payment', 'approves the 900 payment'], '+pump'),
    (['interview accepted Swiggy payment', 'in review accept Swiggy payment'], '+swiggy'),
    (['save the card bill in review', 'save the card bill'], '+bill'),
    (['ok delete the card bill'], '-bill'),
    // The amount heard wrong: the name still finds it, to tap.
    (['accept 215 Kumar'], '+?kumar'),
    (['accept the refund'], '+?'),
    (['accept the bus ticket'], '+?'),
    (['accept everything in review'], '+?bakery kumar swiggy pump bill train'),
    // Never the other way round.
    (["don't accept the card bill"], null),
    (['கார்ட் பில் அக்செப்ட் பண்ணாத'], null),
    (['கார்ட் பில் அக்செப்ட் பண்ண வேண்டாம்'], null),
    // Not about a waiting card.
    (['did I accept the card bill'], null),
    (['spent 250 on tea ok'], null),
    (['save 500 for petrol'], null),
    (['note delete old photos'], null),
    (['remind me to delete the card bill'], null),
    (['delete the shopping note'], null),
    (['பெட்ரோல் 500 சேவ் பண்ணு'], null),
    (['tea or coffee'], null),
  ]) {
    test(readings.first, () => expect(told(readings), expected));
  }

  test('with one card waiting, "accept it" means that one', () {
    final said = parseCommand('accept it', words, now: now)! as ReviewCommand;
    expect(cardsSaid([said], [waiting.first]).sure, isTrue);
    expect(cardsSaid([said], const []).cards, isEmpty);
  });
}
