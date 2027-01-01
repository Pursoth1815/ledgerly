part of 'parse.dart';

// Tamil, spoken or typed: a line is rewritten as the English one the rules
// read, so there is one set of rules. Google's speech writes English words in
// Tamil letters ("கிரெடிட் கார்டுல") and numbers in digits, so both are read
// here. A word this doesn't know stays as it is, in the note or the title.

final _tamilLetter = RegExp('[\u0B80-\u0BFF]');

/// [line] in the rules' English; as it is when it has no Tamil, and null when
/// it is something Loopd doesn't record, such as money borrowed.
String? _fromTamil(String line, CommandWords words) {
  if (!_tamilLetter.hasMatch(line)) return line;
  return _Tamil(line, words).english;
}

/// The everyday words, by how they start, as Tamil adds endings: "டீக்கு",
/// "டீயும்". An empty one says nothing the rules need.
const _stems = {
  // Food and snacks.
  'சாப்பா': 'food', 'சாப்பிட்': 'food', 'லஞ்ச': 'lunch', 'டின்ன': 'dinner', 'பிரேக்': 'breakfast', //
  'டிபன்': 'tiffin', 'டிஃபன்': 'tiffin', 'பிரியாணி': 'biryani', 'தோசை': 'dosa', 'இட்லி': 'idli',
  'பரோட்டா': 'parotta', 'புரோட்டா': 'parotta', 'பீட்சா': 'pizza', 'ஸ்விக்கி': 'Swiggy', 'சோமேட்டோ': 'Zomato',
  'ஜொமேட்டோ': 'Zomato', 'ஹோட்டல்': 'restaurant', 'டீ': 'tea', 'காபி': 'coffee', 'காஃபி': 'coffee', 'ஜூஸ்': 'juice',
  'ஸ்நாக்ஸ்': 'snacks', 'பஜ்ஜி': 'snacks', 'கேக்': 'cake', 'பேக்கரி': 'bakery', 'சமோசா': 'samosa',
  // Groceries.
  'மளிகை': 'groceries', 'குரோசரி': 'groceries', 'காய்கறி': 'vegetables', 'பழம்': 'fruits', 'பழங்': 'fruits',
  'பழத்': 'fruits', 'அரிசி': 'rice', 'முட்டை': 'eggs', 'தயிர்': 'curd', 'சூப்பர்மார்க்': 'supermarket',
  'டிமார்ட்': 'Dmart',
  // Getting about.
  'பஸ்': 'bus', 'பேருந்து': 'bus', 'ட்ரெயின்': 'train', 'டிரெயின்': 'train', 'ரயில்': 'train', 'ஆட்டோ': 'auto',
  'டாக்ஸி': 'taxi', 'மெட்ரோ': 'metro', 'ஊபர்': 'Uber', 'உபர்': 'Uber', 'ஓலா': 'Ola', 'ராபிடோ': 'Rapido',
  'டோல்': 'toll', 'பார்க்கிங்': 'parking', 'பெட்ரோல்': 'petrol', 'டீசல்': 'diesel', 'பைக்': 'bike',
  'ரிப்பேர்': 'repair',
  // Shopping and bills.
  'துணி': 'clothes', 'டிரஸ்': 'dress', 'சட்டை': 'shirt', 'ஷர்ட்': 'shirt', 'செருப்': 'shoes', 'ஷூ': 'shoes',
  'ஷாப்பிங்': 'shopping', 'அமேசான்': 'Amazon', 'பிளிப்கார்ட்': 'Flipkart', 'ரீசார்ஜ்': 'recharge', 'வைஃபை': 'wifi',
  'வாடகை': 'rent', 'இன்சூரன்ஸ்': 'insurance', 'காப்பீடு': 'insurance',
  // Health and films.
  'மருந்து': 'medicine', 'மாத்திரை': 'tablets', 'டாக்டர்': 'doctor', 'ஹாஸ்பிட்ட': 'hospital',
  'ஆஸ்பத்திரி': 'hospital', 'மருத்துவ': 'hospital', 'மெடிக்கல்': 'medical', 'சினிமா': 'cinema', 'மூவி': 'movie',
  'படம்': 'movie', 'படத்து': 'movie', 'தியேட்டர்': 'theatre',
  // How it was paid.
  'கேஷ்': 'cash', 'ரொக்க': 'cash', 'கிரெடிட்': 'credit', 'டெபிட்': 'debit', 'கார்ட': 'card', 'யுபிஐ': 'upi',
  'யூபிஐ': 'upi', 'ஜிபே': 'gpay', 'ஜீபே': 'gpay', 'கூகுள்': 'gpay', 'போன்பே': 'phonepe', 'ஃபோன்பே': 'phonepe',
  'பேடிஎம்': 'paytm',
  // Said around an entry.
  'ரூபா': '', 'ரூவா': '', 'செலவ': '', 'பண்ண': '', 'பண்ணி': '', 'போட்ட': '', 'ஆச்ச': '', 'கொடுத்': '', 'குடுத்': '',
  'தந்த': '', 'வாங்கி': '', 'வாங்குன': '', 'கட்டின': '', 'கட்டுன': '', 'கடன': '', 'கடன்': '', 'திருப்பி': '',
  'திரும்ப': '', 'இருந்து': '', 'மூலம': '', 'வழியா': '', 'கரெக்ட': '', 'தேதி': '', 'அன்னைக்கு': '', 'எனக்கு': '',
  'எவ்வளவு': '', 'எவ்ளோ': '', 'எவ்ளவு': '', 'வந்த': '', 'யூஸ்': '', 'ஃப்ரெண்ட': '', 'ஃபிரண்ட': '', 'ப்ரெண்ட': '',
  'பிரண்ட': '', 'நண்ப': '',
};

/// English words people say in Tamil, mostly what money was for. Google spells
/// them many ways ("எமர்ஜென்சி", "எமெர்ஜன்சி"), so these are also matched by
/// their sound.
const _borrowed = {
  'எமர்ஜென்சி': 'emergency', 'அர்ஜென்ட்': 'urgent', 'ஆபரேஷன்': 'operation', 'ட்ரீட்மென்ட்': 'treatment', //
  'செக்கப்': 'checkup', 'டெஸ்ட்': 'test', 'ஸ்கூல்': 'school', 'காலேஜ்': 'college', 'ஃபீஸ்': 'fees', 'எக்ஸாம்': 'exam',
  'டியூஷன்': 'tuition', 'புக்ஸ்': 'books', 'கோர்ஸ்': 'course', 'ட்ரிப்': 'trip', 'டூர்': 'tour', 'டிக்கெட்': 'ticket',
  'ஃப்ளைட்': 'flight', 'பெர்சனல்': 'personal', 'ஃபேமிலி': 'family', 'பர்த்டே': 'birthday', 'கிஃப்ட்': 'gift',
  'பார்ட்டி': 'party', 'ட்ரீட்': 'treat', 'மேரேஜ்': 'marriage', 'ஃபங்ஷன்': 'function', 'அட்வான்ஸ்': 'advance',
  'டெபாசிட்': 'deposit', 'லோன்': 'loan', 'இஎம்ஐ': 'EMI', 'சேலரி': 'salary', 'பிசினஸ்': 'business', 'ஆபீஸ்': 'office',
  'லேப்டாப்': 'laptop', 'மொபைல்': 'mobile', 'சர்வீஸ்': 'service', 'டிரைவர்': 'driver', 'ஷாப்': 'shop',
  'ஹவுஸ்': 'house', 'மெயின்டனன்ஸ்': 'maintenance', 'இன்டர்நெட்': 'internet', 'சப்ஸ்கிரிப்ஷன்': 'subscription',
  'ஜிம்': 'gym', 'சலூன்': 'salon', 'ஹேர்கட்': 'haircut', 'டொனேஷன்': 'donation', 'கோல்ட்': 'gold',
  // Pages and apps to open.
  'ஸ்கிரீன்': 'screen', 'ஸ்க்ரீன்': 'screen', 'கிரீன்': 'green', 'டைம்': 'time', 'டேப்': 'tab', 'பேஜ்': 'page',
  'ஷீட்': 'sheet', 'லெண்ட்': 'lent', 'லென்ட்': 'lent', 'ஷோ': 'shows', 'ஸ்பெண்ட்': 'spend', 'ட்ரெண்ட்': 'trends',
  'டிரெண்ட்': 'trends', 'டாஸ்': 'tasks', 'டியூஸ்': 'dues', 'டியுஸ்': 'dues', 'ரிவியு': 'review', 'ரிவ்யு': 'review',
  'அஜந்தா': 'agenda', 'அஜண்டா': 'agenda', 'இன்பாக்ஸ்': 'inbox', 'ரிவ்யூ': 'review', 'ரிவியூ': 'review', 'மணி': 'money',
  'நோட்ஸ்': 'notes', 'அஜெண்டா': 'agenda', 'டாஸ்க்': 'tasks', 'வால்ட்': 'vault', 'ட்யூஸ்': 'dues', 'பிளானர்': 'planner',
  'செட்டிங்': 'settings',
  // Cards in the Review Inbox.
  'பேமெண்ட்': 'payment', 'பேமென்ட்': 'payment', 'பெமென்ட்': 'payment', 'பென்மென்ட்': 'payment', 'கார்ட்': 'card',
  'கார்பில்': 'card bill', 'கார்ட்பில்': 'card bill', 'ரிஃபண்ட்': 'refund', 'ரீஃபண்ட்': 'refund', 'ஸ்டோர்': 'stores',
  'டிரான்ஸ்ஃபர்': 'transfer',
  'டிக்கெட்ஸ்': 'tickets',
  'டுடே': 'today',
  'ஆப்': 'app',
  'வாட்ஸ்அப்': 'whatsapp',
  'வாட்ஸப்': 'whatsapp',
  'வாட்ஸாப்': 'whatsapp', 'யூடியூப்': 'youtube', 'இன்ஸ்டா': 'instagram', 'ஃபேஸ்புக்': 'facebook', 'மேப்': 'maps',
  'கேமரா': 'camera', 'குரோம்': 'chrome', 'ஜிமெயில்': 'gmail',
  // Tamil words for the same things.
  'அவசர': 'emergency', 'ஆஸ்பத்ரி': 'hospital', 'கல்யாண': 'wedding', 'பள்ளி': 'school', 'கல்லூரி': 'college',
  'வீட்டு': 'house', 'குடும்ப': 'family', 'பிறந்தநாள்': 'birthday', 'நகை': 'jewellery', 'கோயில்': 'temple',
  'கோவில்': 'temple',
};

/// Short words, which would be the start of too many others.
const _exact = {
  'பால்': 'milk', 'பாலுக்கு': 'milk', 'பில்': 'bill', 'பில்லு': 'bill', 'பில்லுக்கு': 'bill', 'கேஸ்': 'gas', //
  'தண்ணி': 'water', 'தண்ணிக்கு': 'water', 'வடை': 'snacks', 'வடைக்கு': 'snacks',
  // What Google heard for "டீக்கு" (owner's voice test, 1 Jan 2027).
  'டிக்கி': 'tea',
  'ஒரு': '', 'ரூ': '', 'ல': '', 'பே': '', 'அன்று': '', 'என்': '', 'என்னோட': '', 'அவன்': '', 'அவள்': '', 'அவர்': '',
  'பேரு': '', 'பேர்': '', 'பெயர்': '',
  // And for the "ல" of "கார்டுல".
  'உள்ள': '',
};

/// Numbers in words, by how they start. Google mostly writes digits, but not
/// always (owner's phone, 1 Jan 2027).
const _tens = {
  'பத்து': 10, 'பதினஞ்சு': 15, 'பதினைந்து': 15, 'இருபது': 20, 'இருபத்த': 20, 'முப்பது': 30, 'முப்பத்த': 30, //
  'நாற்பது': 40, 'நாப்பது': 40, 'நாற்பத்த': 40, 'நாப்பத்த': 40, 'ஐம்பது': 50, 'அம்பது': 50, 'ஐம்பத்த': 50,
  'அம்பத்த': 50, 'அறுபது': 60, 'அறுபத்த': 60, 'எழுபது': 70, 'எழுபத்த': 70, 'எண்பது': 80, 'எம்பது': 80,
  'எண்பத்த': 80, 'எம்பத்த': 80, 'தொண்ணூறு': 90, 'தொண்ணூத்த': 90, 'நூறு': 100, 'நூத்த': 100, 'நூற்ற': 100,
  'இருநூறு': 200, 'இருநூத்த': 200, 'இருநூற்ற': 200, 'முந்நூறு': 300, 'முன்னூறு': 300, 'முன்னூத்த': 300,
  'நானூறு': 400, 'நானூத்த': 400, 'ஐநூறு': 500, 'ஐந்நூறு': 500, 'ஐநூத்த': 500, 'அறுநூறு': 600, 'அறுநூத்த': 600,
  'எழுநூறு': 700, 'எழுநூத்த': 700, 'எண்ணூறு': 800, 'எண்ணூத்த': 800, 'தொள்ளாயிர': 900, 'ரெண்டாயிர': 2000,
  'இரண்டாயிர': 2000, 'மூவாயிர': 3000, 'மூணாயிர': 3000, 'நாலாயிர': 4000, 'நான்காயிர': 4000, 'ஐயாயிர': 5000,
  'அஞ்சாயிர': 5000, 'ஆறாயிர': 6000, 'ஏழாயிர': 7000, 'எட்டாயிர': 8000, 'ஒன்பதாயிர': 9000, 'ஒம்பதாயிர': 9000,
  'பத்தாயிர': 10000, 'பதினஞ்சாயிர': 15000, 'பதினைந்தாயிர': 15000, 'இருபதாயிர': 20000, 'முப்பதாயிர': 30000,
  'நாற்பதாயிர': 40000, 'ஐம்பதாயிர': 50000, 'அம்பதாயிர': 50000,
};

const _ones = {
  'ஒன்று': 1, 'ஒண்ணு': 1, 'ரெண்டு': 2, 'இரண்டு': 2, 'மூணு': 3, 'மூன்று': 3, 'நாலு': 4, 'நான்கு': 4, 'அஞ்சு': 5, //
  'ஐந்து': 5, 'ஆறு': 6, 'ஏழு': 7, 'எட்டு': 8, 'ஒன்பது': 9, 'ஒம்பது': 9,
};

/// [words] with each number said in words as digits: "ஆயிரத்தி ஐநூறு" and
/// "1.5 ஆயிரம்" are 1500. One to nine count only before money, a time or
/// days, as "ரெண்டு டீ" is not an amount.
List<String> _inDigits(List<String> words) {
  final out = <String>[];
  for (var i = 0; i < words.length; i++) {
    final start = i;
    num total = 0;
    num? part;
    var joins = true;
    for (; i < words.length; i++) {
      final word = words[i];
      final times = word.startsWith('ஆயிர')
          ? 1000
          : word.startsWith('லட்ச')
          ? 100000
          : null;
      if (times != null && (joins || part != null)) {
        total += (part ?? 1) * times;
        part = null;
      } else if (joins) {
        final said = _ones[word] ?? _startOf(_tens, word) ?? num.tryParse(word.replaceAll(',', ''));
        if (said == null) break;
        part = (part ?? 0) + said;
      } else {
        break;
      }
      // "நூத்தி", "ஆயிரத்து": more of the number comes.
      joins = word != 'பத்து' && RegExp('(த்தி|த்து|ற்றி|ற்று)\$').hasMatch(word);
    }
    final number = total + (part ?? 0);
    final next = i < words.length ? words[i] : '';
    final alone = i - start == 1;
    final counts = number >= 10 || const ['ரூ', 'மணி', 'நாள்'].any(next.startsWith);
    if (i == start || (alone && (!_tamilLetter.hasMatch(words[start]) || !counts))) {
      out.add(words[i = start]);
    } else {
      out.add('${number.round()}');
      i--;
    }
  }
  return out;
}

const _tamilMonths = {
  'ஜனவரி': 'january', 'பிப்ரவரி': 'february', 'மார்ச்': 'march', 'ஏப்ரல்': 'april', 'ஜூன்': 'june', //
  'ஜூலை': 'july', 'ஆகஸ்ட': 'august', 'செப்டம்ப': 'september', 'அக்டோப': 'october', 'நவம்ப': 'november',
  'டிசம்ப': 'december',
};

const _tamilWeekdays = {
  'திங்க': 'monday', 'செவ்வா': 'tuesday', 'புதன்': 'wednesday', 'வியாழ': 'thursday', 'வெள்ளி': 'friday', //
  'சனி': 'saturday', 'ஞாயி': 'sunday', 'மண்டே': 'monday', 'டியூஸ்டே': 'tuesday', 'வெட்னஸ்டே': 'wednesday',
  'தர்ஸ்டே': 'thursday', 'ஃப்ரைடே': 'friday', 'சாட்டர்டே': 'saturday', 'சண்டே': 'sunday',
};

/// The English letters as they are said in Tamil. B and P, and D and T, are
/// said alike, so they count as the same.
const _letterNames = {
  'ஏ': 'a', 'பி': 'p', 'சி': 'c', 'டி': 't', 'இ': 'e', 'ஈ': 'e', 'எஃப்': 'f', 'எப்': 'f', 'ஜி': 'g', //
  'எச்': 'h', 'ஹெச்': 'h', 'ஐ': 'i', 'ஜே': 'j', 'கே': 'k', 'எல்': 'l', 'எம்': 'm', 'என்': 'n', 'ஓ': 'o',
  'க்யூ': 'q', 'ஆர்': 'r', 'எஸ்': 's', 'யு': 'u', 'யூ': 'u', 'வி': 'v', 'எக்ஸ்': 'x', 'ஒய்': 'y',
};

/// Banks and UPI said letter by letter. "யு பி" and "ஜிபி" are how Google
/// wrote UPI and GPay in the owner's voice test.
const _spelled = {
  'upi': 'upi', 'up': 'upi', 'gp': 'gpay', 'hdfc': 'hdfc', 'sbi': 'sbi', 'icici': 'icici', 'rbl': 'rbl', //
  'iob': 'iob', 'idfc': 'idfc', 'bob': 'bob', 'pnb': 'pnb', 'tmb': 'tmb', 'kvb': 'kvb', 'cub': 'cub',
};

V? _startOf<V>(Map<String, V> stems, String word) {
  // The longest wins: "டீசல்" is diesel, not tea.
  String? best;
  for (final stem in stems.keys) {
    // An ending takes the dot off the last letter: "பெட்ரோல்", "பெட்ரோலுக்கு".
    final start = stem.endsWith('்') ? stem.substring(0, stem.length - 1) : stem;
    if (word.startsWith(start) && stem.length > (best?.length ?? 0)) best = stem;
  }
  return best == null ? null : stems[best];
}

class _Tamil {
  _Tamil(String line, this.words) {
    final text = line
        // Two-part vowels some keyboards write as two letters.
        .replaceAll('\u0BC6\u0BBE', '\u0BCA')
        .replaceAll('\u0BC7\u0BBE', '\u0BCB');
    final said = [for (final word in text.split(RegExp(r'\s+'))) _trimWord(word)]..removeWhere((word) => word.isEmpty);
    // A note keeps its own words.
    for (final trimmed in _isNote(said.firstOrNull ?? '') ? said : _inDigits(said)) {
      // "Lunch-க்கு", "22ஆம்": the ending says nothing more, except who
      // money was given to.
      final mixed = RegExp('^([^\u0B80-\u0BFF-]+)-?([\u0B80-\u0BFF]+)\$').firstMatch(trimmed);
      if (mixed != null && mixed.group(2)!.endsWith('க்கு')) given.add(raw.length);
      raw.add(mixed?.group(1) ?? trimmed);
      if (trimmed.endsWith('க்கு')) given.add(raw.length - 1);
    }
  }

  final CommandWords words;
  final raw = <String>[];

  /// The places of words that end in "to" (க்கு).
  final given = <int>{};
  final used = <int>{};

  String _at(int i) => i >= 0 && i < raw.length ? raw[i] : '';
  bool _has(List<String> stems) => raw.any((word) => stems.any(word.startsWith));

  static bool _isNote(String word) => const ['நோட்', 'குறிப்பு'].any(word.startsWith);

  /// Just the words, with the day and time last.
  String get phrase {
    final when = _when();
    return [..._rest(), ...when].join(' ');
  }

  /// The word at [at] in English where it is known, else in English letters.
  String _plain(int at) {
    final word = raw[at];
    if (!_tamilLetter.hasMatch(word)) return word;
    final known = _startOf(_borrowed, word) ?? _exact[word] ?? _startOf(_stems, word) ?? '';
    return known.isEmpty ? _latin(_base(word)) : known;
  }

  static const _opens = ['ஓபன்', 'ஓப்பன்', 'திற'];
  static const _around = ['பண்ண', 'பன்ன', 'உள்ள', 'காட்டு', 'காமி', 'கொஞ்ச'];
  static const _asks = [
    'எவ்வள', 'எவ்ளோ', 'எவ்ளவு', 'எத்தன', 'ஏத்தன', 'ஏற்றன', 'ஏட்டன', 'என்ன', 'எப்ப', 'இருக்கு', 'இருக்கா', 'கவுண்ட்', //
  ];

  /// A page or an app to open, a question about a page, or a choice, as the
  /// English rules read it. Null for an entry. The line has no amount.
  String? get _command {
    // "நோட்" starts a note; "நோட்ஸ்" can be the page.
    if (_isNote(_at(0)) && !_at(0).startsWith('நோட்ஸ்')) return null;
    if (_has(const ['ஞாபக', 'நினைவூட்', 'நினைவுபடு', 'ரிமைண்ட', 'ரிமைன்ட'])) return null;

    final opens = _has(_opens);
    if (opens || raw.contains('போ') || _has(const ['காட்டு', 'காமி'])) {
      final said = [
        for (var i = 0; i < raw.length; i++)
          if (raw[i] != 'போ' && ![..._opens, ..._around].any(raw[i].startsWith)) _plain(i),
      ];
      if (said.isNotEmpty && (opens || _pageOf(said) != null)) return 'open ${said.join(' ')}';
    }

    // Money has its own questions below.
    final money = _has(const ['செலவ', 'கடன', 'கொடுத்', 'குடுத்', 'கொடுக்', 'தரணும்', 'தரனும்', 'பாக்கி', 'யார']);
    final page = money ? null : _pageOf([for (var i = 0; i < raw.length; i++) _plain(i)])?.page;
    if (!money && _has(_asks)) {
      if (_has(const ['எப்ப', 'அடுத்த']) &&
          (page == LoopdPage.tickets || _has(const ['ட்ரி', 'ட்ரீ', 'டிரிப்', 'ட்ரெயின்', 'டிரெயின்', 'பஸ்', 'பயண']))) {
        return 'next trip';
      }
      final question = switch (page) {
        LoopdPage.notes => 'how many notes',
        LoopdPage.agenda => 'tasks today',
        LoopdPage.screenTime => 'screen time',
        LoopdPage.review => 'pending review',
        LoopdPage.tickets || LoopdPage.shows => 'next trip',
        LoopdPage.dues => 'who owes me',
        _ when _has(const ['வார']) => 'week ahead',
        _ => null,
      };
      if (question != null) return question;
    }
    if (page == LoopdPage.review || _has(const ['பெண்டிங்', 'பென்டிங்', 'வெயிட்டிங்'])) return 'pending review';
    if (page == LoopdPage.screenTime) return 'screen time';
    return _either;
  }

  /// "பிரியாணியா தோசையா", "பிரியாணி இல்ல தோசை": the choices with "or".
  /// "ஒரு" is how the speech app writes "or" between two words.
  String? get _either {
    final parts = <List<String>>[[]];
    var asked = 0;
    for (var i = 0; i < raw.length; i++) {
      final word = raw[i];
      final or =
          const {'ஆர்', 'ஓர்', 'அல்லது', 'இல்ல', 'இல்லை', 'இல்லன்னா', 'or', 'aur'}.contains(word) ||
          (word == 'ஒரு' && raw.length == 3);
      if (or && i > 0 && i < raw.length - 1) {
        if (parts.last.isNotEmpty) parts.add([]);
        continue;
      }
      // The "ஆ" of a question at its end.
      final ends = word.endsWith('ா') && word.length > 3;
      if (ends) {
        raw[i] = word.endsWith('யா') ? word.substring(0, word.length - 2) : '${word.substring(0, word.length - 1)}்';
        asked++;
      }
      parts.last.add(_startOf(_stems, word) ?? _plain(i));
      raw[i] = word;
      if (ends && i < raw.length - 1) parts.add([]);
    }
    // "பிரியாணி தோசையா": the first "ஆ" is often not heard.
    final lost = parts.length == 1 && asked == 1 && raw.length == 2;
    if (lost && raw.every((word) => (_startOf(_stems, word) ?? '').isNotEmpty)) {
      return parts.single.join(' or ');
    }
    if (parts.length < 2 || parts.any((part) => part.join().isEmpty)) return null;
    return [for (final part in parts) part.join(' ')].join(' or ');
  }

  static const _accept = [
    'அக்செ',
    'அக்ச',
    'ஆக்ச',
    'அப்ரூவ்',
    'கன்ஃபார்ம',
    'கன்பார்ம',
    'கன்ஃபர்ம',
    'கன்பர்ம',
    'கண்டவா',
    'accept',
  ];
  static const _delete = [
    'டெலிட்',
    'டெலீட்',
    'டிலீட்',
    'டிலிட்',
    'நீக்கு',
    'நீக்கிடு',
    'அழிச்',
    'ரிஜெக்ட்',
    'ரிமூவ்',
    'delete',
  ];
  static const _clear = ['கிளியர்', 'க்ளியர்', 'கிளீயர்', 'க்ளீயர்', 'கிளீர்', 'க்ளீர்', 'clear'];

  /// A waiting card to accept or delete, as the English rules read it.
  String? get _reviews {
    // "accept பண்ணாத", "accept வேண்டாம்": do not.
    if (_has(const ['பண்ணாத', 'பண்ணாதே', 'செய்யாத'])) return null;
    final says = {
      for (final (i, word) in raw.indexed)
        if (_accept.any(word.startsWith) || (word == 'கண்ட' && _at(i + 1).startsWith('பார்')))
          i: 'accept'
        else if (_delete.any(word.startsWith))
          i: 'delete'
        else if (_clear.any(word.startsWith))
          i: 'clear'
        else if (word.startsWith('ஓகே') || word.startsWith('சேவ்') || (word == 'சே' && _at(i + 1).startsWith('பண்ண')))
          i: 'save',
    };
    final action = says.values.where((word) => word != 'save').firstOrNull ?? says.values.firstOrNull;
    if (action == null || (action != 'delete' && _has(const ['வேண்டா', 'வேணா']))) return null;
    // "கரண்ட் பில் க்ளியர் பண்ணிட்டேன்" is a bill paid, not a card to clear.
    if (action == 'clear' && raw.any((word) => word.endsWith('ேன்'))) return null;
    // "ஓகே பண்ணு" is always about a card; "500 சேவ் பண்ணு" can be a new entry.
    final okay = _has(const ['ஓகே']) && _has(const ['பண்ண']);
    const around = [
      ..._around,
      'இருக்க',
      'அத',
      'அந்த',
      'இந்த',
      'இத',
      'ஒரு',
      'ரூ',
      'வேண்டா',
      'வேணா',
      'கண்ட',
      'பார்ம்',
      'பார்ன்',
      'ஏதாவது',
      'ஏதாச்சு',
      'இருந்தா',
      'வெயிட்டிங்',
      'பெண்டிங்',
      'பென்டிங்',
      'பெயிண்டிங்',
    ];
    final every = _has(const ['எல்லா', 'மொத்த']);
    return [
      okay && action == 'save' ? 'accept' : action,
      if (every) 'all',
      for (var i = 0; i < raw.length; i++)
        if (!says.containsKey(i) && ![...around, 'எல்லா', 'மொத்த'].any(raw[i].startsWith)) _plain(i),
    ].where((word) => word.isNotEmpty).join(' ');
  }

  /// A ticket to book, as the English rules read it. The words of a question, a
  /// card to settle or a payment made are left to their own rules.
  String? get _ticket {
    const tickets = {
      'டிக்கெட்': 'ticket', 'டிக்கட்': 'ticket', 'ட்ரெயின்': 'train', 'டிரெயின்': 'train', 'ட்ரைன்': 'train', //
      'ரயில்': 'train', 'பஸ்': 'bus', 'பேருந்து': 'bus',
    };
    const books = [
      'போடணு',
      'போடனு',
      'போடு',
      'போட',
      'புக்',
      'எடுக்க',
      'எடுக்கணு',
      'ரிசர்வ்',
      'பிளான்',
      'ப்ளான்',
      'ஜெனரல்',
    ];
    const around = [..._around, 'வேணு', 'வேண்டு', 'எனக்கு', 'ஒரு', 'கிளாஸ்', 'போக', 'ஊருக்கு', 'தேதி', 'அன்னைக்கு'];
    const from = ['லிருந்து', 'லேருந்து', 'லேர்ந்து', 'லருந்து', 'ருந்து', 'இருந்து', 'இருந்'];
    for (var i = 0; i + 1 < raw.length; i++) {
      final ticket = _word(i + 1).startsWith('ticket') || _startOf(tickets, raw[i + 1]) == 'ticket';
      if (ticket && _tatkalBefore.hasMatch(_sound(_word(i)))) raw[i] = 'தட்கல்';
    }
    // "தட் கல்" is one word.
    for (var i = 0; i + 1 < raw.length; i++) {
      if (_isTatkal(_word(i)) || !_isTatkal(_word(i) + _word(i + 1))) continue;
      raw.replaceRange(i, i + 2, const ['தட்கல்']);
      final after = {for (final at in given) at > i ? at - 1 : at};
      given
        ..clear()
        ..addAll(after);
    }
    final tatkal = [for (var i = 0; i < raw.length; i++) _isTatkal(_word(i))].contains(true);
    bool any(Iterable<String> starts) => raw.any((word) => starts.any(word.startsWith));
    final named = [for (var i = 0; i < raw.length; i++) _startOf(tickets, raw[i]) ?? _word(i)].any(_tickets.contains);
    if (!tatkal && !(named && (any(books) || raw.any(_books.contains)))) return null;
    if (any([
          ..._asks,
          ..._accept,
          ..._delete,
          ..._clear,
          ..._opens,
          'காட்டு',
          'காமி',
          'யார',
          'ஞாபக',
          'நினைவ',
          'ரிமை',
        ]) ||
        raw.any((word) => word.endsWith('ேன்') || word.endsWith('ாச்சு')) ||
        any(const ['படம்', 'படத்து', 'மூவி', 'சினிமா', 'ஷோ', 'ஃப்ளைட்', 'பிளைட்'])) {
      return null;
    }
    final before = {...used};
    final when = _when();
    final out = <String>['book'];
    for (var i = 0; i < raw.length; i++) {
      final word = raw[i];
      if (used.contains(i) || from.contains(word) || _starts(word, books) || _starts(word, around)) continue;
      if (_isTatkal(_word(i))) {
        out.add('tatkal');
      } else if (_startOf(tickets, word) case final ticket?) {
        out.add(ticket);
      } else if (const {'ஏசி', 'ஏ.சி'}.any(word.startsWith)) {
        out.add('ac');
      } else if (const {'நான்', 'நன்', 'ஸ்லீப்பர்', 'சிலீப்பர்', 'ஸ்லீபர்'}.contains(word)) {
        out.add('non');
      } else if (const {'டு', 'டூ'}.contains(word)) {
        out.add('to');
      } else if (!_tamilLetter.hasMatch(word)) {
        out.add(word);
      } else {
        final town = _startOf(_towns, word) ?? _capital(_latin(_base(word)));
        final leaves = from.any(word.endsWith) || from.contains(_at(i + 1));
        // "book" keeps it apart from a word before it: "பத்தாம் தேதி மதுரைக்கு".
        out.addAll(leaves ? ['from', town] : [if (given.contains(i)) 'book', town, if (given.contains(i)) 'ku']);
      }
    }
    if (out.any((word) => _amountOf(word) != null)) {
      used
        ..clear()
        ..addAll(before);
      return null;
    }
    return [...out, ...when.where((word) => !word.startsWith('at '))].join(' ');
  }

  static bool _starts(String word, List<String> starts) => starts.any(word.startsWith);

  /// The word at [at] in English letters.
  String _word(int at) => _tamilLetter.hasMatch(raw[at]) ? _latin(raw[at]) : raw[at].toLowerCase();

  String? get english {
    if (_ticket case final ticket?) return ticket;
    if (_reviews case final review? when _review(review, words) != null) return review;
    final amount = [for (var i = 0; i < raw.length; i++) i]
        .where((i) => !used.contains(i) && _amountOf(raw[i]) != null);
    final command = amount.isEmpty ? _command : null;
    if (command != null) return command;
    if (_isNote(_at(0))) return 'note ${raw.skip(1).join(' ')}';
    final when = _when();
    if (_has(const ['ஞாபக', 'நினைவூட்', 'நினைவுபடு', 'ரிமைண்ட', 'ரிமைன்ட', 'டாஸ்க்'])) return _reminder(when);

    final asks = _has(const ['யார', 'எவ்வளவு', 'எவ்ளோ', 'எவ்ளவு']);
    final loan = _has(const ['கடன்', 'கடன', 'லெண்ட்', 'லென்ட்']);
    if (amount.isEmpty && asks) {
      if (loan || _has(const ['தரணும்', 'தரனும்', 'கொடுக்கணும்', 'பாக்கி'])) {
        final person = _person();
        return person == null ? 'who owes me' : 'what does ${person.name} owe';
      }
      if (_has(const ['செலவ'])) return ['spent', ..._rest(), ...when].join(' ');
      return null;
    }

    bool verb(List<String> starts, String end) =>
        raw.any((word) => starts.any(word.startsWith) && RegExp('($end)\$').hasMatch(word));
    const gave = ['கொடுத்', 'குடுத்', 'தந்த', 'அனுப்பி'];
    // "குடுத்த" for "குடுத்தேன்", when the line says to whom.
    final iGave = verb(gave, 'ேன்') || (given.isNotEmpty && verb(gave, 'த|தா'));
    final theyGave = verb(gave, 'ான்|ாள்|ார்|ாரு|ாங்க');
    final came = _has(const ['வந்த']);
    final took = verb(const ['வாங்கி', 'வாங்குன'], 'ேன்');
    final back = _has(const ['திருப்பி', 'திரும்ப']);
    // Borrowed, or given back to them: Lending's own sheet has those.
    if ((loan && took) || (back && iGave)) return null;
    if (theyGave || (back && (took || came))) {
      final person = _person();
      final name = person?.name ?? _name();
      if (name == null || amount.isEmpty) return null;
      final number = raw[amount.first];
      used.add(amount.first);
      return [name, 'paid back', number, ..._rest(), ...when].join(' ');
    }
    if (loan || iGave) {
      final person = _person();
      // "500 கொடுத்தேன்" to someone not in Lending is a payment.
      if (loan || person != null) {
        final name = person?.name ?? _name();
        final number = amount.isEmpty ? null : raw[amount.first];
        if (amount.isNotEmpty) used.add(amount.first);
        final rest = _rest();
        final money = rest.where(_isMoneyWord).toList();
        final about = rest.where((word) => !_isMoneyWord(word)).toList();
        return [
          'lent',
          ?number,
          if (name != null) 'to $name',
          ...money,
          ...when,
          if (about.isNotEmpty) ...['for', ...about],
        ].join(' ');
      }
    }
    if (amount.isEmpty) return null;
    return ['spent', ..._rest(), ...when].join(' ');
  }

  String _reminder(List<String> when) {
    final title = [
      for (var i = 0; i < raw.length; i++)
        if (!used.contains(i) &&
            !const [
              'ஞாபக', 'நினைவூட்', 'நினைவுபடு', 'ரிமைண்ட', 'ரிமைன்ட', 'டாஸ்க்', 'கரெக்ட', 'எனக்கு', 'பண்ண', //
            ].any(raw[i].startsWith))
          raw[i],
    ];
    return ['remind me to', ...title, ...when].join(' ');
  }

  /// The words not used yet, each in English where it is known.
  List<String> _rest() {
    final out = <String>[];
    for (var i = 0; i < raw.length; i++) {
      if (used.contains(i)) continue;
      final word = raw[i];
      final next = _at(i + 1);
      if (!_tamilLetter.hasMatch(word)) {
        out.add(word);
        continue;
      }
      // "மதிய சாப்பாடு" is lunch.
      if (next.startsWith('சாப்பா') || next.startsWith('சாப்பிட்')) {
        final meal = word.startsWith('மதிய')
            ? 'lunch'
            : word.startsWith('காலை')
            ? 'breakfast'
            : const ['ராத்திரி', 'நைட்', 'இரவு'].any(word.startsWith)
            ? 'dinner'
            : null;
        if (meal != null) {
          out.add(meal);
          i++;
          continue;
        }
      }
      if (_letters(i) case final said?) {
        out.addAll(said.words);
        i += said.used - 1;
        continue;
      }
      if (_exact[word] ?? _startOf(_stems, word) case final known?) {
        if (known.isNotEmpty) out.add(known);
        continue;
      }
      // "ரெண்டு" is two, not the owner's Rent account.
      if (_ones.containsKey(word)) {
        out.add(_latin(word));
        continue;
      }
      if (_saved(i) case final saved?) {
        out.add(saved.name);
        i += saved.used - 1;
        continue;
      }
      // Never Tamil letters, so that the same reason is always written the same
      // (owner, 1 Jan 2027).
      out.add(_borrowedWord(word) ?? _latin(_base(word)));
    }
    return out;
  }

  static String? _borrowedWord(String word) {
    if (_startOf(_borrowed, word) case final known?) return known;
    // Only the vowels are heard differently. Short words sound too much alike.
    String bones(String said) => _sound(_latin(said)).replaceAll(RegExp('[aeiou]'), '');
    final heard = bones(_base(word));
    return heard.length < 4 ? null : _borrowed.entries.where((entry) => bones(entry.key) == heard).firstOrNull?.value;
  }

  /// Letters said one by one from [at]: "எச் டி எஃப் சி யு பி" is "hdfc
  /// upi". Null unless they all belong to names it knows.
  ({List<String> words, int used})? _letters(int at) {
    final letters = StringBuffer();
    var end = at;
    while (end < raw.length && !used.contains(end)) {
      final said = _spell(raw[end]);
      if (said == null) break;
      letters.write(said);
      end++;
    }
    var left = letters.toString();
    if (left.length < 2) return null;
    final names = {
      for (final account in words.accounts)
        for (final bank in _bankWords(account.bankName)) bank: bank,
      ..._spelled,
    };
    final found = <String>[];
    while (left.isNotEmpty) {
      String alike(String name) => name.replaceAll('b', 'p').replaceAll('d', 't');
      final fits = names.keys.where((name) => name.length > 1 && left.startsWith(alike(name))).toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      if (fits.isEmpty) return null;
      found.add(names[fits.first]!);
      left = left.substring(fits.first.length);
    }
    return (words: found, used: end - at);
  }

  String? _spell(String word) {
    final out = StringBuffer();
    var left = word;
    while (left.isNotEmpty) {
      final name =
          (_letterNames.keys.where(left.startsWith).toList()..sort((a, b) => b.length.compareTo(a.length))).firstOrNull;
      if (name == null) return null;
      out.write(_letterNames[name]);
      left = left.substring(name.length);
    }
    return out.toString();
  }

  static bool _isMoneyWord(String word) =>
      const {'cash', 'upi', 'gpay', 'phonepe', 'paytm', 'credit', 'debit', 'card'}.contains(word) ||
      _spelled.containsKey(word);

  // --- Days and times -------------------------------------------------------

  /// The day and the time, in the words when.dart reads, and uses them up.
  List<String> _when() {
    final day = <String>[];
    final time = <String>[];
    void take(List<String> into, int at, int count, String said) {
      if (into.isNotEmpty) return;
      into.add(said);
      used.addAll([for (var i = at; i < at + count; i++) i]);
    }

    for (var i = 0; i < raw.length; i++) {
      if (used.contains(i)) continue;
      final word = raw[i];
      final next = _at(i + 1);
      final number = RegExp(r'^(\d{1,2})(?:st|nd|rd|th)?$').firstMatch(word)?.group(1);
      if (number != null && next.startsWith('மணி') || RegExp(r'^\d{1,2}:\d{2}$').hasMatch(word)) {
        final part = [
          i - 1,
          if (next.startsWith('மணி')) i + 2 else i + 1,
        ].where((j) => _partOfDay(j) != null).firstOrNull;
        final half = part == null ? '' : _partOfDay(part)!;
        // Midday is 12 to 5 pm, and 11 in the morning.
        final hour = int.parse(word.split(':').first);
        final said = half == 'noon' ? (hour == 11 ? 'am' : 'pm') : half;
        take(
          time,
          i,
          next.startsWith('மணி') ? 2 : 1,
          'at ${word.contains(':') ? word : '$word:00'}${hour > 12 ? '' : said}',
        );
        if (part != null) used.add(part);
      } else if (const ['இன்னைக்கு', 'இன்னிக்கு', 'இன்று', 'டுடே'].any(word.startsWith)) {
        take(day, i, 1, 'today');
      } else if (const ['முந்தாநா', 'முந்தாநே'].any(word.startsWith)) {
        take(day, i, 1, 'day before yesterday');
      } else if (const ['நேத்து', 'நேற்று', 'எஸ்டர்டே'].any(word.startsWith)) {
        final before = next.startsWith('முன்தின') || next.startsWith('முந்தின');
        take(day, i, before ? 2 : 1, before ? 'day before yesterday' : 'yesterday');
      } else if (const ['நாளன்னை', 'நாளன்னி', 'நாளைக்கழி', 'நாளைமறு'].any(word.startsWith)) {
        take(day, i, 1, 'day after tomorrow');
      } else if (const ['நாளை', 'டுமாரோ'].any(word.startsWith)) {
        final after = next.startsWith('மறுநா') || next.startsWith('கழி');
        take(day, i, after ? 2 : 1, after ? 'day after tomorrow' : 'tomorrow');
      } else if (number != null && next.startsWith('நாள்')) {
        final third = _at(i + 2);
        final ago = third.startsWith('முன்');
        final later = third.startsWith('கழி') || third.startsWith('அப்புறம்');
        if (ago || later) take(day, i, 3, ago ? '$number days ago' : 'in $number days');
      } else if (_month(word) case final month?) {
        final date = RegExp(r'^(\d{1,2})(?:st|nd|rd|th)?$').firstMatch(next)?.group(1);
        if (date != null && !_at(i + 2).startsWith('ரூ')) {
          take(day, i, 2, 'on $date $month${_year(i + 2)}');
        } else if (i > 0 && !used.contains(i - 1) && RegExp(r'^\d{1,2}(st|nd|rd|th)?$').hasMatch(_at(i - 1))) {
          take(day, i - 1, 2, 'on ${_at(i - 1)} $month${_year(i + 1)}');
        }
      } else if (number != null && next.startsWith('தேதி') && _month(_at(i - 1)) == null) {
        take(day, i, 2, 'on ${number}th');
      } else if (const {'இந்த', 'போன', 'கடந்த'}.contains(word) && const ['மாச', 'மாத', 'வார'].any(next.startsWith)) {
        take(day, i, 2, '${word == 'இந்த' ? 'this' : 'last'} ${next.startsWith('வார') ? 'week' : 'month'}');
      } else if (_startOf(_tamilWeekdays, word) case final weekday?) {
        final before = _at(i - 1);
        final which = const {'போன', 'கடந்த'}.contains(before)
            ? 'last '
            : const {'அடுத்த', 'வர்ற', 'வர'}.contains(before)
            ? 'next '
            : '';
        final ends = next.startsWith('கிழமை') ? 2 : 1;
        take(day, which.isEmpty ? i : i - 1, which.isEmpty ? ends : ends + 1, 'on $which$weekday');
      }
    }
    return [...day, ...time];
  }

  static String? _month(String word) => word == 'மே' ? 'may' : _startOf(_tamilMonths, word);

  String _year(int at) {
    final year = int.tryParse(_at(at));
    if (year == null || year < 2000 || year > 2099 || _at(at + 1).startsWith('ரூ')) return '';
    used.add(at);
    return ' $year';
  }

  String? _partOfDay(int at) {
    final word = _at(at);
    if (const ['காலை', 'காலைல', 'மார்னிங்'].any(word.startsWith)) return 'am';
    if (const ['மதிய', 'மத்தியான'].any(word.startsWith)) return 'noon';
    if (const ['சாயங்கால', 'சாயந்தர', 'மாலை', 'ஈவினிங்', 'ராத்திரி', 'இரவு', 'நைட்'].any(word.startsWith)) return 'pm';
    return null;
  }

  // --- Names ----------------------------------------------------------------

  /// Someone in Lending the line names, in Tamil letters or English ones.
  /// The closest wins; two as close is nobody.
  KnownPerson? _person() {
    ({KnownPerson person, int at, double far})? best;
    var tie = false;
    for (var i = 0; i < raw.length; i++) {
      if (used.contains(i) || _amountOf(raw[i]) != null) continue;
      for (final person in words.people) {
        final name = _words(person.name);
        if (name.isEmpty) continue;
        final far = _apart(raw[i], name.first);
        if (far == null || (best != null && far > best.far)) continue;
        tie = best != null && far == best.far && best.person.id != person.id;
        best = (person: person, at: i, far: far);
      }
    }
    if (best == null || tie) return null;
    used.add(best.at);
    // The second name, when it was said too.
    final name = _words(best.person.name);
    if (name.length > 1 && _at(best.at + 1).isNotEmpty && _apart(_at(best.at + 1), name[1]) != null) {
      used.add(best.at + 1);
    }
    return best.person;
  }

  /// A name not in Lending yet, in English letters: the one money was given
  /// to, else the first word it doesn't know. A guess, to correct in the form.
  String? _name() {
    final unknown = [
      for (var i = 0; i < raw.length; i++)
        if (!used.contains(i) &&
            _amountOf(raw[i]) == null &&
            _exact[raw[i]] == null &&
            _startOf(_stems, raw[i]) == null &&
            _letters(i) == null)
          i,
    ];
    final at = unknown.where(given.contains).firstOrNull ?? unknown.firstOrNull;
    if (at == null) return null;
    used.add(at);
    return _capital(_latin(_base(raw[at])));
  }

  /// A shop, an account or a bank the owner has, said in Tamil letters.
  ({String name, int used})? _saved(int at) {
    final names = [
      for (final shop in words.shops.keys) _words(shop),
      for (final account in words.accounts) ...[
        for (final word in _words(account.nickname))
          if (!_generic.contains(word)) [word],
        for (final word in _bankWords(account.bankName)) [word],
      ],
    ]..sort((a, b) => b.length.compareTo(a.length));
    for (final name in names) {
      if (name.isEmpty || at + name.length > raw.length) continue;
      if ([for (var i = 0; i < name.length; i++) _apart(raw[at + i], name[i])].contains(null)) continue;
      return (name: name.join(' '), used: name.length);
    }
    return null;
  }

  /// How far [word] sounds from [name], 0 for the same; null when it is
  /// another word.
  static double? _apart(String word, String name) {
    final to = _sound(name);
    double? best;
    for (final form in {word, _base(word)}) {
      final from = _sound(_latin(form));
      final longest = from.length > to.length ? from.length : to.length;
      if (longest == 0) continue;
      final far = _edits(from, to) / longest;
      // One letter in five or more.
      if (far <= 0.2 && (best == null || far < best)) best = far;
    }
    return best;
  }

  /// A word without "to", "from" or "with" at its end: "அருணுக்கு" is
  /// "அருண்".
  static String _base(String word) {
    for (final (ending, instead) in const [
      ('கிட்டயிருந்து', ''), ('கிட்டேர்ந்து', ''), ('கிட்டருந்து', ''), ('கிட்ட', ''), ('வுக்காக', ''), //
      ('ுக்காக', '்'), ('வுக்கு', ''), ('ுக்கு', '்'), ('க்காக', ''), ('க்கு', ''), ('விடம்', ''), ('ிடம்', '்'),
      ('்ல', '்'), ('ுல', '்'),
    ]) {
      if (word.length > ending.length + 1 && word.endsWith(ending)) {
        return word.substring(0, word.length - ending.length) + instead;
      }
    }
    return word;
  }
}

const _vowels = {
  'அ': 'a', 'ஆ': 'a', 'இ': 'i', 'ஈ': 'i', 'உ': 'u', 'ஊ': 'u', 'எ': 'e', 'ஏ': 'e', 'ஐ': 'ai', 'ஒ': 'o', 'ஓ': 'o', //
  'ஔ': 'au',
};
const _vowelSigns = {
  'ா': 'a', 'ி': 'i', 'ீ': 'i', 'ு': 'u', 'ூ': 'u', 'ெ': 'e', 'ே': 'e', 'ை': 'ai', 'ொ': 'o', 'ோ': 'o', 'ௌ': 'au', //
  '்': '',
};
const _consonants = {
  'க': 'k', 'ங': 'n', 'ச': 's', 'ஞ': 'n', 'ட': 'd', 'ண': 'n', 'த': 'th', 'ந': 'n', 'ப': 'p', 'ம': 'm', 'ய': 'y', //
  'ர': 'r', 'ல': 'l', 'வ': 'v', 'ழ': 'zh', 'ள': 'l', 'ற': 'r', 'ன': 'n', 'ஜ': 'j', 'ஷ': 'sh', 'ஸ': 's', 'ஹ': 'h',
};

/// A Tamil word in English letters: "கார்த்திக்" is "karthik".
String _latin(String word) {
  final out = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    final letter = word[i];
    if (_consonants[letter] case final sound?) {
      final next = i + 1 < word.length ? word[i + 1] : '';
      // A doubled letter is one: "த்த" is "th", "ட்ட" is "t".
      if (next == '்' && i + 2 < word.length && word[i + 2] == letter) {
        out.write(letter == 'ட' ? 't' : sound);
        final after = i + 3 < word.length ? word[i + 3] : '';
        out.write(_vowelSigns[after] ?? 'a');
        i += _vowelSigns.containsKey(after) ? 3 : 2;
        continue;
      }
      out.write(letter == 'ட' && i == 0 ? 't' : sound);
      out.write(_vowelSigns[next] ?? 'a');
      if (_vowelSigns.containsKey(next)) i++;
    } else if (letter != 'ஃ') {
      out.write(_vowels[letter] ?? letter);
    }
  }
  return out.toString();
}

/// How a name sounds, with the letters Tamil writes alike as one.
String _sound(String name) {
  var s = name.toLowerCase();
  for (final (from, to) in const [
    ('zh', 'l'), ('sh', 's'), ('ch', 's'), ('th', 't'), ('dh', 't'), ('ph', 'p'), ('bh', 'p'), ('ee', 'i'), //
    ('oo', 'u'), ('j', 's'), ('z', 's'), ('d', 't'), ('b', 'p'), ('f', 'p'), ('g', 'k'), ('c', 'k'), ('q', 'k'),
    ('w', 'v'), ('h', ''),
  ]) {
    s = s.replaceAll(from, to);
  }
  return s.replaceAllMapped(RegExp(r'(.)\1+'), (match) => match.group(1)!);
}

/// The letters to change, add or take out to get from [a] to [b].
int _edits(String a, String b) {
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final change = row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      next.add([change, row[j] + 1, next[j - 1] + 1].reduce((x, y) => x < y ? x : y));
    }
    row = next;
  }
  return row.last;
}
