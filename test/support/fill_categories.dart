import 'package:loopd/core/ledger/ledger_engine.dart';

/// Adds the eleven categories that take a fresh install to the limit: the
/// colours the fourteen defaults leave free, each with a free icon.
Future<List<String>> fillCategories(LedgerEngine ledger) async {
  const colours = [9, 11, 13, 14, 15, 16, 18, 19, 20, 22, 23];
  const icons = ['gift', 'phone', 'car', 'plane', 'book', 'cap', 'paw', 'dumbbell', 'scissors', 'wifi', 'bolt'];
  return [
    for (var i = 0; i < colours.length; i++)
      await ledger.addCategory(name: 'Extra ${i + 1}', colour: colours[i], icon: icons[i]),
  ];
}
