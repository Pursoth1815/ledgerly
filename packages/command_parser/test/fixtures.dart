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
