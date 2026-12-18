import 'package:command_parser/command_parser.dart';
import 'package:test/test.dart';

/// The text tools on made-up copied text, as in mockup 12d.
void main() {
  const copied =
      '  Tickets ₹2,400 by 20 Dec\n'
      'snacks   ₹350\n'
      '\n'
      'Hotel ₹4,500 on 24 Dec\n'
      'snacks   ₹350\n'
      'cab ₹1,200 ·  call 98765 43210';

  List<String> run(TextTool tool) => runTool(tool, copied).lines;

  test('every line is tidied and empty lines are left out', () {
    expect(tidyLines(copied), [
      'Tickets ₹2,400 by 20 Dec',
      'snacks ₹350',
      'Hotel ₹4,500 on 24 Dec',
      'snacks ₹350',
      'cab ₹1,200 · call 98765 43210',
    ]);
    expect(run(TextTool.tidySpacing), tidyLines(copied));
  });

  test('sort lines, case aside', () {
    expect(run(TextTool.sortLines), [
      'cab ₹1,200 · call 98765 43210',
      'Hotel ₹4,500 on 24 Dec',
      'snacks ₹350',
      'snacks ₹350',
      'Tickets ₹2,400 by 20 Dec',
    ]);
  });

  test('remove repeats keeps the first and counts the rest', () {
    final result = runTool(TextTool.removeRepeats, copied);
    expect(result.lines, hasLength(4));
    expect(result.repeats, 1);
  });

  test('numbered, bullets and the three cases', () {
    expect(run(TextTool.numberedList).first, '1. Tickets ₹2,400 by 20 Dec');
    expect(run(TextTool.bullets).last, '• cab ₹1,200 · call 98765 43210');
    expect(run(TextTool.upperCase)[2], 'HOTEL ₹4,500 ON 24 DEC');
    expect(run(TextTool.lowerCase)[0], 'tickets ₹2,400 by 20 dec');
    expect(run(TextTool.titleCase)[1], 'Snacks ₹350');
  });

  test('pull amounts, dates and phone numbers', () {
    final amounts = runTool(TextTool.pullAmounts, copied);
    expect(amounts.lines, ['₹2,400', '₹350', '₹4,500', '₹350', '₹1,200']);
    expect(amounts.totalPaise, 880000);
    expect(run(TextTool.pullDates), ['20 Dec', '24 Dec']);
    expect(run(TextTool.pullPhones), ['98765 43210']);
    expect(runTool(TextTool.pullAmounts, 'Rs. 40.50 and INR 12').totalPaise, 5250);
  });

  test('count words', () {
    final count = runTool(TextTool.countWords, copied);
    expect(count.words, 20);
    expect(count.lineCount, 5);
  });
}
