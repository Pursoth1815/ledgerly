/// Everyday words for the fourteen categories every install starts with,
/// keyed by the category's name in lower case. Those names are fixed (owner,
/// 8 Dec 2026), so a word finds its category on any phone. A category the
/// owner added is found by its name instead.
library;

const _keywords = <String, Set<String>>{
  'food': {
    'lunch', 'dinner', 'breakfast', 'food', 'meal', 'meals', 'biryani', 'restaurant', 'dosa', 'idli', 'parotta', //
    'pizza', 'burger', 'swiggy', 'zomato', 'tiffin', 'thali', 'shawarma', 'noodles', 'mess',
  },
  'snacks': {'tea', 'coffee', 'snack', 'snacks', 'juice', 'chai', 'bakery', 'chips', 'cake', 'samosa', 'puffs'},
  'groceries': {
    'grocery', 'groceries', 'vegetables', 'veggies', 'milk', 'fruits', 'fruit', 'rice', 'provisions', //
    'supermarket', 'dmart', 'bigbasket', 'blinkit', 'zepto', 'curd', 'eggs',
  },
  'travel': {'bus', 'train', 'auto', 'cab', 'taxi', 'metro', 'uber', 'ola', 'rapido', 'flight', 'toll', 'parking'},
  'shopping': {'shopping', 'clothes', 'shirt', 'shoes', 'dress', 'amazon', 'flipkart', 'myntra', 'ajio', 'meesho'},
  'bills': {'bill', 'electricity', 'eb', 'recharge', 'wifi', 'internet', 'broadband', 'water', 'gas', 'dth'},
  'health': {'medicine', 'medicines', 'tablets', 'doctor', 'hospital', 'pharmacy', 'clinic', 'medical', 'dentist'},
  'fuel': {'petrol', 'diesel', 'fuel', 'cng'},
  'movies': {'movie', 'movies', 'cinema', 'film', 'theatre', 'pvr', 'inox'},
  'rent': {'rent'},
  'subscriptions': {'subscription', 'netflix', 'spotify', 'prime', 'hotstar', 'youtube'},
  'insurance': {'insurance', 'premium', 'lic'},
  'investments': {'sip', 'investment', 'stocks', 'shares', 'nps', 'apy'},
};

/// Two-word names: "ice cream" is Snacks, "mutual fund" is Investments.
const _pairs = {('ice', 'cream'): 'snacks', ('mutual', 'fund'): 'investments', ('mutual', 'funds'): 'investments'};

/// The default category [word] (with the [next] word) points to, in lower
/// case, or null.
String? categoryNameFor(String word, String? next) {
  if (_pairs[(word, next ?? '')] case final name?) return name;
  for (final MapEntry(key: name, value: words) in _keywords.entries) {
    if (words.contains(word)) return name;
  }
  return null;
}

/// Whether [word] is one of the everyday words above, so not the name of
/// someone paying back, as Arun is in "Arun paid 2000".
bool isEverydayWord(String word) => categoryNameFor(word, null) != null;
