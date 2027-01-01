import 'package:command_parser/command_parser.dart';

/// Made-up accounts, people and shops, as in the mockups. No real names or
/// digits.
const words = CommandWords(
  accounts: [
    KnownAccount(
      id: 'federal',
      type: AccountType.bank,
      nickname: 'Federal Primary',
      bankName: 'Federal Bank',
      digits: '208',
      isDefault: true,
    ),
    KnownAccount(id: 'hdfc', type: AccountType.bank, nickname: 'HDFC Savings', bankName: 'HDFC Bank', digits: '6603'),
    KnownAccount(
      id: 'sbi',
      type: AccountType.bank,
      nickname: 'Rent account',
      bankName: 'State Bank of India',
      digits: '5172',
    ),
    KnownAccount(
      id: 'kiwi',
      type: AccountType.card,
      nickname: 'Kiwi card',
      bankName: 'YES Bank',
      digits: '7781',
      isDefault: true,
    ),
    KnownAccount(id: 'hdfc-card', type: AccountType.card, nickname: 'Millennia', bankName: 'HDFC Bank', digits: '3349'),
    KnownAccount(
      id: 'amazon-card',
      type: AccountType.card,
      nickname: 'Amazon Pay card',
      bankName: 'ICICI Bank',
      digits: '9035',
    ),
  ],
  categories: [
    KnownCategory(id: 'category-food', name: 'Food'),
    KnownCategory(id: 'category-snacks', name: 'Snacks'),
    KnownCategory(id: 'category-groceries', name: 'Groceries'),
    KnownCategory(id: 'category-travel', name: 'Travel'),
    KnownCategory(id: 'category-shopping', name: 'Shopping'),
    KnownCategory(id: 'category-bills', name: 'Bills'),
    KnownCategory(id: 'category-health', name: 'Health'),
    KnownCategory(id: 'category-fuel', name: 'Fuel'),
    KnownCategory(id: 'category-fun', name: 'Movies'),
    KnownCategory(id: 'category-rent', name: 'Rent'),
    KnownCategory(id: 'category-subscriptions', name: 'Subscriptions'),
    KnownCategory(id: 'category-insurance', name: 'Insurance'),
    KnownCategory(id: 'category-investments', name: 'Investments'),
    KnownCategory(id: 'category-misc', name: 'Misc'),
    KnownCategory(id: 'gifts', name: 'Gifts'),
  ],
  people: [
    KnownPerson(id: 'arun', name: 'Arun', owedPaise: 350000),
    KnownPerson(id: 'karthik', name: 'Karthik Raj', owedPaise: 200000),
    KnownPerson(id: 'divya', name: 'Divya', owedPaise: 70000),
    KnownPerson(id: 'meena', name: 'Meena', owedPaise: 0),
  ],
  shops: {'star bakery': 'category-snacks', 'kumar stores': 'category-groceries'},
);

/// Tuesday 17 November 2026, 10:00, as on the mockups.
final now = DateTime(2026, 11, 17, 10);

/// Each phrase and what it should become; null means "not a draft".
final phrases = <(String, Command?)>[
  // Expenses (mockup 12 and the proposal's table).
  (
    'spent 250 on lunch hdfc upi',
    const ExpenseCommand(
      amountPaise: 25000,
      method: PayMethod.upi,
      accountId: 'hdfc',
      categoryId: 'category-food',
      note: 'Lunch',
    ),
  ),
  (
    'spent 40 on tea cash',
    const ExpenseCommand(amountPaise: 4000, method: PayMethod.cash, categoryId: 'category-snacks', note: 'Tea'),
  ),
  ('250 lunch', const ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Lunch')),
  ('Lunch 250', const ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Lunch')),
  ('paid ₹1,200 for petrol', const ExpenseCommand(amountPaise: 120000, categoryId: 'category-fuel', note: 'Petrol')),
  ('spent rs 2.5k on shoes', const ExpenseCommand(amountPaise: 250000, categoryId: 'category-shopping', note: 'Shoes')),
  ('spent 2k at dmart', const ExpenseCommand(amountPaise: 200000, categoryId: 'category-groceries', note: 'Dmart')),
  ('spent 62.50 on juice', const ExpenseCommand(amountPaise: 6250, categoryId: 'category-snacks', note: 'Juice')),
  ('550rs movie', const ExpenseCommand(amountPaise: 55000, categoryId: 'category-fun', note: 'Movie')),
  (
    'spent 800 on ice cream',
    const ExpenseCommand(amountPaise: 80000, categoryId: 'category-snacks', note: 'Ice cream'),
  ),
  // The account: by bank, nickname, digits, or the card the line says.
  (
    'spent 1500 on shoes kiwi',
    const ExpenseCommand(
      amountPaise: 150000,
      method: PayMethod.card,
      accountId: 'kiwi',
      categoryId: 'category-shopping',
      note: 'Shoes',
    ),
  ),
  ('spent 900 card', const ExpenseCommand(amountPaise: 90000, method: PayMethod.card)),
  ('spent 900 on hdfc card', const ExpenseCommand(amountPaise: 90000, method: PayMethod.card, accountId: 'hdfc-card')),
  (
    'spent 900 on hdfc credit card for dinner',
    const ExpenseCommand(
      amountPaise: 90000,
      method: PayMethod.card,
      accountId: 'hdfc-card',
      categoryId: 'category-food',
      note: 'Dinner',
    ),
  ),
  ('spent 250 hdfc 3349', const ExpenseCommand(amountPaise: 25000, method: PayMethod.card, accountId: 'hdfc-card')),
  ('paid 300 by gpay from sbi', const ExpenseCommand(amountPaise: 30000, method: PayMethod.upi, accountId: 'sbi')),
  ('spent 600 on amazon', const ExpenseCommand(amountPaise: 60000, categoryId: 'category-shopping', note: 'Amazon')),
  (
    'spent 600 on amazon pay card',
    const ExpenseCommand(amountPaise: 60000, method: PayMethod.card, accountId: 'amazon-card'),
  ),
  // Shops named before, and a category of the owner's own.
  (
    'spent 130 at star bakery',
    const ExpenseCommand(amountPaise: 13000, categoryId: 'category-snacks', shop: 'star bakery'),
  ),
  (
    'spent 1,450 Kumar Stores upi',
    const ExpenseCommand(
      amountPaise: 145000,
      method: PayMethod.upi,
      categoryId: 'category-groceries',
      shop: 'Kumar Stores',
    ),
  ),
  ('spent 700 on gifts for amma', const ExpenseCommand(amountPaise: 70000, categoryId: 'gifts', note: 'Amma')),
  // Lending.
  (
    'lent 5000 to Arun for bike repair',
    const LoanCommand(amountPaise: 500000, name: 'Arun', personId: 'arun', about: 'Bike repair'),
  ),
  ('lent 600 to ravi', const LoanCommand(amountPaise: 60000, name: 'Ravi')),
  ('gave ravi 600 cash', const LoanCommand(amountPaise: 60000, name: 'Ravi', accountId: cashAccountId)),
  (
    'lend 1k to karthik from hdfc',
    const LoanCommand(amountPaise: 100000, name: 'Karthik Raj', personId: 'karthik', accountId: 'hdfc'),
  ),
  ('lent to divya', const LoanCommand(name: 'Divya', personId: 'divya')),
  ('Arun paid 2000', const RepaymentCommand(name: 'Arun', amountPaise: 200000, personId: 'arun')),
  (
    'arun paid back 1500 to hdfc',
    const RepaymentCommand(name: 'Arun', amountPaise: 150000, personId: 'arun', accountId: 'hdfc'),
  ),
  (
    'Karthik Raj returned 550 cash',
    const RepaymentCommand(name: 'Karthik Raj', amountPaise: 55000, personId: 'karthik', accountId: cashAccountId),
  ),
  ('got 700 from divya', const RepaymentCommand(name: 'Divya', amountPaise: 70000, personId: 'divya')),
  ('Ravi paid 450', const RepaymentCommand(name: 'Ravi', amountPaise: 45000)),
  ('lunch paid 250', const ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Lunch paid')),
  // Tasks.
  (
    'task call electrician tomorrow 6pm',
    TaskCommand(title: 'Call electrician', due: DateTime(2026, 11, 18), minute: 18 * 60),
  ),
  ('remind me to renew insurance on 5 Dec', TaskCommand(title: 'Renew insurance', due: DateTime(2026, 12, 5))),
  ('remind me to pay 550 rent on 5th december', TaskCommand(title: 'Pay 550 rent', due: DateTime(2026, 12, 5))),
  // 7:30 has passed at 10:00, so it is tomorrow's.
  ('task water plants 7:30 am', TaskCommand(title: 'Water plants', due: DateTime(2026, 11, 18), minute: 7 * 60 + 30)),
  ('task gym at 18:30', TaskCommand(title: 'Gym', due: DateTime(2026, 11, 17), minute: 18 * 60 + 30)),
  ('todo book tickets next friday', TaskCommand(title: 'Book tickets', due: DateTime(2026, 11, 20))),
  ('task fill form on tuesday', TaskCommand(title: 'Fill form', due: DateTime(2026, 11, 24))),
  ('task pay fees in 3 days', TaskCommand(title: 'Pay fees', due: DateTime(2026, 11, 20))),
  ('task renew licence 2 Jan', TaskCommand(title: 'Renew licence', due: DateTime(2027, 1, 2))),
  ('task buy milk', const TaskCommand(title: 'Buy milk')),
  ('remind me', const TaskCommand(title: '')),
  // Notes keep the words as typed.
  ('note gate code is 4471', const NoteCommand('gate code is 4471')),
  ('Note: Wi-Fi name Loopd-Home', const NoteCommand('Wi-Fi name Loopd-Home')),
  ('notes', const NoteCommand('')),
  // The day it was paid and who was paid (owner, 19 Dec 2026): "on" a date,
  // "to" someone, "from" an account. A date is never after today.
  (
    'spent 305 on Swiggy on 24th November to Swiggy',
    ExpenseCommand(amountPaise: 30500, categoryId: 'category-food', shop: 'Swiggy', date: DateTime(2025, 11, 24)),
  ),
  (
    'spent 460 on 12th nov to Star Bakery from kiwi card',
    ExpenseCommand(
      amountPaise: 46000,
      method: PayMethod.card,
      accountId: 'kiwi',
      categoryId: 'category-snacks',
      shop: 'Star Bakery',
      date: DateTime(2026, 11, 12),
    ),
  ),
  (
    'paid 1240 to Kumar Stores 15/11 hdfc',
    ExpenseCommand(
      amountPaise: 124000,
      method: PayMethod.upi,
      accountId: 'hdfc',
      categoryId: 'category-groceries',
      shop: 'Kumar Stores',
      date: DateTime(2026, 11, 15),
    ),
  ),
  (
    'spent 80 on tea yesterday',
    ExpenseCommand(amountPaise: 8000, categoryId: 'category-snacks', date: DateTime(2026, 11, 16), note: 'Tea'),
  ),
  (
    'spent 640 to Meena on 10-11-26 via upi',
    ExpenseCommand(amountPaise: 64000, method: PayMethod.upi, shop: 'Meena', date: DateTime(2026, 11, 10)),
  ),
  (
    'spent 250 on lunch on monday',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2026, 11, 16), note: 'Lunch'),
  ),
  (
    'spent 250 on lunch on 24 dec',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2025, 12, 24), note: 'Lunch'),
  ),
  (
    'spent 250 on lunch on 17/11/2026',
    const ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Lunch'),
  ),
  // Text tools (Phase 10, part 3): the whole line is the tool's name.
  // Decide for me (Phase 13, part 2).
  ('dosa or biryani', const ChoiceCommand(['Dosa', 'Biryani'])),
  ('dosa, biryani or idli', const ChoiceCommand(['Dosa', 'Biryani', 'Idli'])),
  ('dosa, biryani, or idli?', const ChoiceCommand(['Dosa', 'Biryani', 'Idli'])),
  ('tea OR coffee or Tea', const ChoiceCommand(['Tea', 'Coffee'])),
  ('should I walk or take the bus', const ChoiceCommand(['Walk', 'Take the bus'])),
  ('either beach or hills', const ChoiceCommand(['Beach', 'Hills'])),
  ('pick 7 pm or 8 pm', const ChoiceCommand(['7 pm', '8 pm'])),
  ('dosa or', null),
  ('or', null),
  ('tea or tea', null),
  ('dosa, biryani', null),
  ('orange juice', null),
  ('which is better tea or coffee', null),
  (
    'spent 250 on tea or coffee',
    const ExpenseCommand(amountPaise: 25000, categoryId: 'category-snacks', note: 'Tea or coffee'),
  ),
  ('task buy milk or curd', const TaskCommand(title: 'Buy milk or curd')),
  ('note dosa or biryani', const NoteCommand('dosa or biryani')),
  ('sort lines', const ToolCommand(TextTool.sortLines)),
  ('Remove duplicates', const ToolCommand(TextTool.removeRepeats)),
  ('count words', const ToolCommand(TextTool.countWords)),
  ('pull amounts', const ToolCommand(TextTool.pullAmounts)),
  ('phone numbers', const ToolCommand(TextTool.pullPhones)),
  ('title case.', const ToolCommand(TextTool.titleCase)),
  ('sort out the bills', null),
  // Questions (Phase 10, part 2): the Ask rows, the proposal's table and
  // the summaries of mockup 12c.
  ('who owes me', const OwedQuestion()),
  ('is there anything pending in review', const SummaryQuestion(Summary.toReview)),
  ('anything to review?', const SummaryQuestion(Summary.toReview)),
  ('review', const SummaryQuestion(Summary.toReview)),
  ('ரிவ்யூல ஏதாவது இருக்கா', const SummaryQuestion(Summary.toReview)),
  // Opening a page or an app.
  ('open screen time', const OpenCommand('Screen time', LoopdPage.screenTime)),
  ('open screen timer', const OpenCommand('Screen time', LoopdPage.screenTime)),
  ('open the review sheets', const OpenCommand('Review Inbox', LoopdPage.review)),
  ('Open my dues page', const OpenCommand('Dues', LoopdPage.dues)),
  ('open WhatsApp', const OpenCommand('WhatsApp', null)),
  ('ஸ்கிரீன் டைம் ஓபன் பண்ணு', const OpenCommand('Screen time', LoopdPage.screenTime)),
  ('ரிவ்யூ ஓபன் பண்ணு', const OpenCommand('Review Inbox', LoopdPage.review)),
  ('நோட்ஸ் ஓபன் பண்ணு', const OpenCommand('Notes', LoopdPage.notes)),
  ('வாட்ஸ்அப் ஓபன் பண்ணு', const OpenCommand('Whatsapp', null)),
  ('ஓபன் ஸ்கிரீன் டைம்', const OpenCommand('Screen time', LoopdPage.screenTime)),
  ('ஸ்கிரீன் டைம் எவ்ளோ இருக்கு', const ScreenTimeQuestion()),
  ('லென்ட் ஓபன் பண்ணு', const OpenCommand('Dues', LoopdPage.dues)),
  ('அஜெண்டா உள்ள போ', const OpenCommand('Agenda', LoopdPage.agenda)),
  ('எவ்வளவு நோட்ஸ் இருக்கு நம்ம கிட்ட', const SummaryQuestion(Summary.notes)),
  ('நோட்ஸ் கவுண்ட் எவ்ளோ இருக்கு', const SummaryQuestion(Summary.notes)),
  ('ஷோஸ் ஓபன் பண்ணு', const OpenCommand('Shows', LoopdPage.shows)),
  ('ஸ்பெண்ட் ட்ரெண்ட்ஸ் ஓபன் பண்ணு', const OpenCommand('Spending trends', LoopdPage.trends)),
  ('மோர் ஓபன் பண்ணு', const OpenCommand('More', LoopdPage.more)),
  ('செட்டிங்ஸ் போ', const OpenCommand('More', LoopdPage.more)),
  ('டிக்கெட்ஸ் காட்டு', const OpenCommand('Tickets', LoopdPage.tickets)),
  ('அடுத்த ட்ரீட் எப்போ', const NextTripQuestion()),
  ('எத்தனை டாஸ் பெண்டிங் இருக்கு', const TasksTodayQuestion()),
  ('இன்னைக்கு என்ன டாஸ்க் இருக்கு', const TasksTodayQuestion()),
  ('இந்த வாரம் என்ன இருக்கு', const SummaryQuestion(Summary.weekAhead)),
  ('யாரு எனக்கு காசு தரணும்', const OwedQuestion()),
  ('notes open pannu', const OpenCommand('Notes', LoopdPage.notes)),
  ('screen time open panu', const OpenCommand('Screen time', LoopdPage.screenTime)),
  ('open spend trends in the money tab', const OpenCommand('Spending trends', LoopdPage.trends)),
  ('go to agenda', const OpenCommand('Agenda', LoopdPage.agenda)),
  ('show my tickets', const OpenCommand('Tickets', LoopdPage.tickets)),
  ('how many notes do I have', const SummaryQuestion(Summary.notes)),
  ('notes count', const SummaryQuestion(Summary.notes)),
  ('evlo notes iruku', const SummaryQuestion(Summary.notes)),
  ('go to the gym', null),
  // A choice, in the ways it is said and heard.
  for (final line in const [
    'biryani or dosa', 'biryani aur dosa', 'பிரியாணியா தோசையா', 'பிரியாணி தோசையா', 'பிரியாணி இல்ல தோசை', //
    'பிரியாணி ஒரு தோசை', 'பிரியாணி or தோசை',
  ])
    (line, const ChoiceCommand(['Biryani', 'Dosa'])),
  // "Juice" is a page's mishearing only after open.
  ('ஜூஸ் ஓபன் பண்ணு', const OpenCommand('Juice', LoopdPage.shows, sure: false)),
  ('ஜூஸ் 40', const ExpenseCommand(amountPaise: 4000, categoryId: 'category-snacks', note: 'Juice')),
  (
    'Aage 500 to Arun for school fees',
    const LoanCommand(amountPaise: 50000, name: 'Arun', personId: 'arun', about: 'School fees'),
  ),
  (
    'I learn 300 to Arun for petrol',
    const LoanCommand(amountPaise: 30000, name: 'Arun', personId: 'arun', about: 'Petrol'),
  ),
  ('open land', const OpenCommand('Land', LoopdPage.dues, sure: false)),
  (
    'Island and 250 to Arun for lunch',
    const LoanCommand(amountPaise: 25000, name: 'Arun', personId: 'arun', about: 'Lunch'),
  ),
  ('lent 250 Ravi for lunch', const LoanCommand(amountPaise: 25000, name: 'Ravi', about: 'Lunch')),
  // An account may have the reason's name: Rent account.
  ('lent 250 to Arun for rent', const LoanCommand(amountPaise: 25000, name: 'Arun', personId: 'arun', about: 'Rent')),
  // "I" before what was done, and "lent" as it is often heard.
  ('I gave 250 to Ravi', const LoanCommand(amountPaise: 25000, name: 'Ravi')),
  (
    'I lent 250 to Arun for school fees',
    const LoanCommand(amountPaise: 25000, name: 'Arun', personId: 'arun', about: 'School fees'),
  ),
  ('I length 250 to Ravi', const LoanCommand(amountPaise: 25000, name: 'Ravi')),
  ('learnt 250 to Ravi', const LoanCommand(amountPaise: 25000, name: 'Ravi')),
  ("I've spent 250 on lunch", _lunch),
  ('I got 2000 from Arun', const RepaymentCommand(name: 'Arun', amountPaise: 200000, personId: 'arun')),
  ('Who owes me?', const OwedQuestion()),
  ('what does arun owe', const OwedQuestion(personId: 'arun', name: 'Arun')),
  ('how much does Karthik Raj owe me?', const OwedQuestion(personId: 'karthik', name: 'Karthik Raj')),
  ('Next trip', const NextTripQuestion()),
  ('when is my train?', const NextTripQuestion()),
  ('Spent this month', SpendQuestion(from: DateTime(2026, 11), to: DateTime(2026, 12), period: 'in November')),
  (
    'how much did I spend on food this month',
    SpendQuestion(from: DateTime(2026, 11), to: DateTime(2026, 12), period: 'in November', categoryId: 'category-food'),
  ),
  (
    'spend on HDFC card in October',
    SpendQuestion(from: DateTime(2026, 10), to: DateTime(2026, 11), period: 'in October', accountId: 'hdfc-card'),
  ),
  ('spent today', SpendQuestion(from: DateTime(2026, 11, 17), to: DateTime(2026, 11, 18), period: 'today')),
  (
    'spent cash yesterday',
    SpendQuestion(
      from: DateTime(2026, 11, 16),
      to: DateTime(2026, 11, 17),
      period: 'yesterday',
      method: PayMethod.cash,
    ),
  ),
  (
    'spending this week by upi',
    SpendQuestion(from: DateTime(2026, 11, 16), to: DateTime(2026, 11, 18), period: 'this week', method: PayMethod.upi),
  ),
  ('expenses last month', SpendQuestion(from: DateTime(2026, 10), to: DateTime(2026, 11), period: 'in October')),
  ('spent in december', SpendQuestion(from: DateTime(2025, 12), to: DateTime(2026), period: 'in December 2025')),
  (
    'spent on travel in march 2026',
    SpendQuestion(from: DateTime(2026, 3), to: DateTime(2026, 4), period: 'in March', categoryId: 'category-travel'),
  ),
  (
    'spent on lunch',
    SpendQuestion(from: DateTime(2026, 11), to: DateTime(2026, 12), period: 'in November', categoryId: 'category-food'),
  ),
  ('tasks today', const TasksTodayQuestion()),
  ("what's due today", const TasksTodayQuestion()),
  ('screen time today', const ScreenTimeQuestion()),
  ('week ahead', const SummaryQuestion(Summary.weekAhead)),
  ('my week', const SummaryQuestion(Summary.weekAhead)),
  ('month so far', const SummaryQuestion(Summary.monthSoFar)),
  ('lending by person', const SummaryQuestion(Summary.lendingByPerson)),
  ('lending', const SummaryQuestion(Summary.lendingByPerson)),
  // A task about a question is still a task; a line with an amount is
  // never a question.
  ('task check screen time', const TaskCommand(title: 'Check screen time')),
  ('spent 300 this month', const ExpenseCommand(amountPaise: 30000, note: 'This month')),
  // Nothing this part knows.
  ('what is love', null),
  ('pizza with the team', null),
  ('', null),
];

const _lunch = ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Lunch');

/// Spoken lines as Google wrote them, most from the owner's voice test with
/// made-up lines (1 Jan 2027), and Tamil as it is said.
final spoken = <(String, Command?)>[
  // English.
  (
    'spend 250 on petrol yesterday',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-fuel', date: DateTime(2026, 11, 16), note: 'Petrol'),
  ),
  (
    'paid 250 for groceries by credit card sorry 1250',
    const ExpenseCommand(amountPaise: 125000, method: PayMethod.card, categoryId: 'category-groceries'),
  ),
  (
    'remind me to renew insurance tomorrow at 9:00 a.m.',
    TaskCommand(title: 'Renew insurance', due: DateTime(2026, 11, 18), minute: 9 * 60),
  ),
  (
    'spent 500 on petrol on 22nd October at 6:30 p.m.',
    ExpenseCommand(
      amountPaise: 50000,
      categoryId: 'category-fuel',
      date: DateTime(2026, 10, 22),
      minute: 18 * 60 + 30,
      note: 'Petrol',
    ),
  ),
  (
    'spent 500 on petrol on 22nd',
    ExpenseCommand(amountPaise: 50000, categoryId: 'category-fuel', date: DateTime(2026, 10, 22), note: 'Petrol'),
  ),
  (
    'lent 5000 to Arun yesterday for bike repair',
    LoanCommand(
      amountPaise: 500000,
      name: 'Arun',
      personId: 'arun',
      about: 'Bike repair',
      date: DateTime(2026, 11, 16),
    ),
  ),
  (
    'Arun paid back 2000 on 12 nov',
    RepaymentCommand(name: 'Arun', amountPaise: 200000, personId: 'arun', date: DateTime(2026, 11, 12)),
  ),
  // Spending in Tamil.
  ('மதிய சாப்பாட்டுக்கு ஒரு 250 ரூபாய் செலவாச்சு', _lunch),
  (
    'டிக்கி 40 ரூபா கேஷ்',
    const ExpenseCommand(amountPaise: 4000, method: PayMethod.cash, categoryId: 'category-snacks', note: 'Tea'),
  ),
  (
    'டீக்கு 40 ரூபாய் கேஷ்',
    const ExpenseCommand(amountPaise: 4000, method: PayMethod.cash, categoryId: 'category-snacks', note: 'Tea'),
  ),
  (
    'நேத்து பெட்ரோலுக்கு ஒரு 500 ரூபாய் போட்டேன்',
    ExpenseCommand(amountPaise: 50000, categoryId: 'category-fuel', date: DateTime(2026, 11, 16), note: 'Petrol'),
  ),
  (
    'லஞ்சுக்கு 250 செலவு பண்ண எச் டி எஃப் சி யு பி',
    const ExpenseCommand(
      amountPaise: 25000,
      method: PayMethod.upi,
      accountId: 'hdfc',
      categoryId: 'category-food',
      note: 'Lunch',
    ),
  ),
  (
    'குரோசரிஸ்க்கு 1200 கிரெடிட் கார்டுல',
    const ExpenseCommand(amountPaise: 120000, method: PayMethod.card, categoryId: 'category-groceries'),
  ),
  (
    'பெட்ரோல் 300 ஜிபி',
    const ExpenseCommand(amountPaise: 30000, method: PayMethod.upi, categoryId: 'category-fuel', note: 'Petrol'),
  ),
  (
    'டீசல் 2 ஆயிரம் கிவி கார்டுல',
    const ExpenseCommand(
      amountPaise: 200000,
      method: PayMethod.card,
      accountId: 'kiwi',
      categoryId: 'category-fuel',
      note: 'Diesel',
    ),
  ),
  ('Lunch-க்கு 250 செலவு பண்ணேன்', _lunch),
  (
    'குமார் ஸ்டோர்ஸ்ல 1,450 ரூபாய்',
    const ExpenseCommand(amountPaise: 145000, categoryId: 'category-groceries', shop: 'kumar stores'),
  ),
  ('டிரைவருக்கு 500 கொடுத்தேன்', const ExpenseCommand(amountPaise: 50000, note: 'Driver')),
  // Numbers in words, and what Google adds or mishears.
  (
    'இன்னைக்கு சாப்பிடறதுக்கு ஒரு நூறு ரூபா யூஸ் பண்ணு கிவி கார்டில்',
    const ExpenseCommand(amountPaise: 10000, method: PayMethod.card, accountId: 'kiwi', categoryId: 'category-food'),
  ),
  (
    'சாப்பாட்டுக்கு 100 ரூபாய் கிரெடிட் கார்ட் உள்ள கொடுத்தேன்',
    const ExpenseCommand(amountPaise: 10000, method: PayMethod.card, categoryId: 'category-food'),
  ),
  ('லஞ்சுக்கு இருநூத்தி ஐம்பது ரூபாய்', _lunch),
  (
    'ரெண்டு லஞ்சுக்கு இருநூத்தி ஐம்பது',
    const ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', note: 'Rendu lunch'),
  ),
  (
    'பெட்ரோலுக்கு ஆயிரத்தி ஐநூறு',
    const ExpenseCommand(amountPaise: 150000, categoryId: 'category-fuel', note: 'Petrol'),
  ),
  ('பெட்ரோல் 1.5 ஆயிரம்', const ExpenseCommand(amountPaise: 150000, categoryId: 'category-fuel', note: 'Petrol')),
  (
    'லஞ்சுக்கு ஐநூறு ரூபாய் ஆறு மணிக்கு',
    const ExpenseCommand(amountPaise: 50000, categoryId: 'category-food', minute: 6 * 60, note: 'Lunch'),
  ),
  ('அருணுக்கு ஐயாயிரம் கடன் கொடுத்தேன்', const LoanCommand(amountPaise: 500000, name: 'Arun', personId: 'arun')),
  ('என் ஃப்ரெண்ட் நூறு அவன் பேரு ரவி கடன் கொடுத்தேன்', const LoanCommand(amountPaise: 10000, name: 'Ravi')),
  ('நோட் ஐநூறு பேர்', const NoteCommand('ஐநூறு பேர்')),
  // Days and times in Tamil.
  (
    'அக்டோபர் 22 பெட்ரோல் 500',
    ExpenseCommand(amountPaise: 50000, categoryId: 'category-fuel', date: DateTime(2026, 10, 22), note: 'Petrol'),
  ),
  (
    '22 அக்டோபர் பெட்ரோலுக்கு 500 ரூபாய்',
    ExpenseCommand(amountPaise: 50000, categoryId: 'category-fuel', date: DateTime(2026, 10, 22), note: 'Petrol'),
  ),
  (
    'டிசம்பர் 22ஆம் தேதி லஞ்சுக்கு 250',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2025, 12, 22), note: 'Lunch'),
  ),
  (
    '22ஆம் தேதி லஞ்சுக்கு 250',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2026, 10, 22), note: 'Lunch'),
  ),
  (
    'முந்தாநாள் சாயங்காலம் 6 மணிக்கு லஞ்சுக்கு 250',
    ExpenseCommand(
      amountPaise: 25000,
      categoryId: 'category-food',
      date: DateTime(2026, 11, 15),
      minute: 18 * 60,
      note: 'Lunch',
    ),
  ),
  (
    '3 நாள் முன்னாடி லஞ்சுக்கு 250',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2026, 11, 14), note: 'Lunch'),
  ),
  (
    'போன வெள்ளிக்கிழமை லஞ்சுக்கு 250',
    ExpenseCommand(amountPaise: 25000, categoryId: 'category-food', date: DateTime(2026, 11, 13), note: 'Lunch'),
  ),
  ('இன்னைக்கு லஞ்சுக்கு 250', _lunch),
  // Lending in Tamil: a name is matched by its sound.
  ('அருணுக்கு 5000 ரூபாய் கடன் கொடுத்தேன்', const LoanCommand(amountPaise: 500000, name: 'Arun', personId: 'arun')),
  ('அருணுக்கு 500 கடன் கொடுத்தேன்', const LoanCommand(amountPaise: 50000, name: 'Arun', personId: 'arun')),
  ('அருணுக்கு 500 கொடுத்தேன்', const LoanCommand(amountPaise: 50000, name: 'Arun', personId: 'arun')),
  (
    'நேத்து கார்த்திக்கு 1000 கடன் கொடுத்தேன் கேஷ்',
    LoanCommand(
      amountPaise: 100000,
      name: 'Karthik Raj',
      personId: 'karthik',
      accountId: cashAccountId,
      date: DateTime(2026, 11, 16),
    ),
  ),
  (
    'அருணுக்கு பைக் ரிப்பேருக்கு 5000 கடன் கொடுத்தேன்',
    const LoanCommand(amountPaise: 500000, name: 'Arun', personId: 'arun', about: 'Bike repair'),
  ),
  // What it was for is never in Tamil letters, however it was spelled.
  for (final line in const [
    'அருணுக்கு ஒரு 2000 குடுத்தா எமர்ஜென்சி',
    'அருணுக்கு 2000 கொடுத்த எமெர்ஜன்சி',
    'அருணுக்கு அவசரத்துக்கு 2000 கடன் கொடுத்தேன்',
  ])
    (line, const LoanCommand(amountPaise: 200000, name: 'Arun', personId: 'arun', about: 'Emergency')),
  (
    'அருணுக்கு ஸ்கூல் ஃபீஸ்க்கு 2000 குடுத்தேன்',
    const LoanCommand(amountPaise: 200000, name: 'Arun', personId: 'arun', about: 'School fees'),
  ),
  // A word it doesn't know, in English letters.
  ('குடைக்கு 300 கொடுத்தேன்', const ExpenseCommand(amountPaise: 30000, note: 'Kudai')),
  ('ரவிக்கு 600 கடன் கொடுத்தேன்', const LoanCommand(amountPaise: 60000, name: 'Ravi')),
  ('அருண் 2000 திருப்பி கொடுத்தான்', const RepaymentCommand(name: 'Arun', amountPaise: 200000, personId: 'arun')),
  ('திவ்யா 700 கொடுத்தாங்க', const RepaymentCommand(name: 'Divya', amountPaise: 70000, personId: 'divya')),
  ('அருண்கிட்ட 2000 கடன் வாங்கினேன்', null),
  ('அருணுக்கு 2000 திருப்பி கொடுத்தேன்', null),
  // Tasks, notes and questions in Tamil.
  (
    'கரெக்டா நாளைக்கு 9:00 மணிக்கு இன்சூரன்ஸ் கட்டணும் ஞாபகப்படுத்து',
    TaskCommand(title: 'இன்சூரன்ஸ் கட்டணும்', due: DateTime(2026, 11, 18), minute: 9 * 60),
  ),
  (
    'நாளைக்கு சாயங்காலம் 6 மணிக்கு பால் வாங்கணும் ஞாபகப்படுத்து',
    TaskCommand(title: 'பால் வாங்கணும்', due: DateTime(2026, 11, 18), minute: 18 * 60),
  ),
  ('நோட் கேட் கோடு 4471', const NoteCommand('கேட் கோடு 4471')),
  ('யார் எனக்கு கடன் தரணும்', const OwedQuestion()),
  ('அருண் எவ்வளவு தரணும்', const OwedQuestion(personId: 'arun', name: 'Arun')),
  ('இந்த மாசம் எவ்வளவு செலவு', SpendQuestion(from: DateTime(2026, 11), to: DateTime(2026, 12), period: 'in November')),
  // Words it doesn't know make nothing.
  ('பெட்ரோல் கிரைண்டர் ஜிபி', null),
  ('வணக்கம்', null),
];
