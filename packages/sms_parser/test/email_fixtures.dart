/// Bank alert emails in the wording of the owner's banks (Phase 6), as
/// Gmail's notification holds them. Scrambled (CLAUDE.md): every digit,
/// name, reference, phone number and link is made up, and so is every
/// small shop. Only the banks' own wording is kept, because that is what is
/// read.
library;

class EmailFixture {
  const EmailFixture(this.name, this.body);

  final String name;
  final String body;
}

final dec = DateTime(2026, 12, 8, 20);

const emailFixtures = <EmailFixture>[
  EmailFixture('icici_neft', '''
Dear Customer,

You have made an online NEFT payment of Rs. 12,400.00 towards Asha K on Dec 02, 2026 at 09:41 p.m. from your ICICI Bank Savings Account XXXX2210. The Transaction ID is IN45120098765432.

If you have not initiated this request, please call our Customer Care.

Never share your card number, OTP, CVV, user ID, password, etc. with anyone, even if the person claims to be from ICICI Bank. Bank employees will never ask you for these details.

Sincerely,
Team ICICI Bank'''),
  EmailFixture('icici_imps', '''
Dear Customer,

You have made an online IMPS payment of Rs. 2,750.00 towards Asha K on Dec 02, 2026 at 08:15 p.m. from your ICICI Bank Savings Account XXXX2210. The Transaction ID is 451200987654.

If you have not initiated this request, please call our Customer Care.

Never share your card number, OTP, CVV, user ID, password, etc. with anyone, even if the person claims to be from ICICI Bank. Bank employees will never ask you for these details.

Sincerely,
Team ICICI Bank'''),
  EmailFixture('icici_card', '''
Dear Customer,

Your ICICI Bank Credit Card XX4417 has been used for a transaction of INR 349.00 on Dec 05, 2026 at 11:22:07. Info: GOOGLEPLAY.

The Available Credit Limit on your card is INR 1,12,345.67 and Total Credit Limit is INR 1,50,000.00. The above limits are a total of the limits of all the Credit Cards issued to the primary card holder, including any supplementary cards.

In case you have not done this transaction, to report it please call on 18001234 or SMS BLOCK space 4417 to 9876500000 from your registered mobile number and if you are outside India, call on 04000000000.

In case you require any further information, you may call our Customer Care or write to us at care@example.com

Contact your RM @ Express Relationship Banking 022-00000000.


Never share your OTP, URN, CVV or passwords with anyone even if the person claims to be a bank employee.

Sincerely,

Team ICICI Bank'''),
  EmailFixture('hdfc_upi', '''
Dear Customer,

Greetings from HDFC Bank!

Rs.640.00 is debited from your account ending 5520 towards VPA ******1234@ybl (RAVI M) on 05-12-26.

UPI transaction reference no.: 634512309876.

If you did not authorize this transaction, please report it immediately at:
a. When in India (Toll free): 000 000 0000
b. When abroad: 9100 00000000
c. Or SMS 'BLOCK UPI' to 9876500000.

We're here to support you in every step of the way.

Warm regards,
HDFC Bank'''),
  EmailFixture('hdfc_card', '''
Dear Customer,

Greetings from HDFC Bank.

We would like to inform you that Rs. 318.00 has been debited from your HDFC Bank Credit Card ending 2290 towards RSP*SWIGGY PVT LTD FOO on 27 Nov, 2026 at 13:45:10.
To check your available balance, outstanding amount, or view recent transactions, you may use:
Mycards:https://example.com/cards
WhatsApp Banking:https://example.com/wa

Important Note:
If you did not authorise this transaction, please act immediately. Your safety is our top priority, and we are here to help.

What You Can Do:
Report Unauthorised Transaction
Call HDFC Bank Helpline at 000 000 0000
Block Your Credit Card:
Via SMS
From your registered mobile number, type BLOCK CC 2290
Send it to 9876500000

Need Help?
Call us at 000 000 0000 (Toll-free, across India)

Warm Regards,
HDFC Bank'''),
  EmailFixture('sbi_card', '''
Dear Cardholder,

This is to inform you that,

Rs.412.50 spent on your SBI Credit Card ending with 7731 at LAKEAUTOSERVICES on 29-11-26 via UPI (Ref No. 634400112233).. Txn. not done by you? Report at https://example.com/dispute . If you have not authorized this transaction please contact the SBI Card helpline at 00 00 00 00 (prefix local STD code) or 000 000 0000.
Safe Banking Tip: Never share your Card Number, CVV, PIN, OTP, Internet Banking User ID, Password or URN with anyone, even if the caller claims to be a bank employee.
Warm regards,

SBI Card'''),
  EmailFixture(
    'rbl_card',
    '''
	INR1,275.00 spent at LAKE VIEW MEALS on RBL Bank credit card (5566) on 28-11-2026.AVL limit- INR52,100.00. Not you? Call 022-0000000''',
  ),
  EmailFixture('yes_card', '''
Dear Customer,
Greetings from YES BANK.

INR 185.00 has been spent on your YES BANK Credit Card ending with 4417 at UPI_LAKE MESS on 07-12-2026 at 01:12:45 pm. Avl Bal INR 1,23,456.00. In case of suspicious transaction, to block your card, SMS BLKCC {Space}{Last 4 digits of card number} to 9876500000 from registered mobile number

You can also write to us at care@example.com. If you would like to view any other details regarding your account, please login to YES BANK Net Banking service at www.example.com.

Kindly notify the Bank of any unauthorized electronic banking transaction at the earliest, as the longer the delay in reporting, the higher the risk of loss.

This is a system generated message. Please do not reply to this mail.
Sincerely,
YES BANK'''),
];

/// A card's "payment received" email (RBL, owner, 13 Dec 2026): the bill paid
/// through BBPS, as its SMS also tells. Not a spend, so it is kept apart from
/// [emailFixtures]. Scrambled as above.
const rblPaymentEmail = '''
Dear ASHA R,

A payment of Rs.2380.00 has been received towards your RBL Bank Credit Card ending with 42 on 11-12-2026 through BBPS. Payment is subject to realization.

Available Credit Limit on your Card is Rs. 54000.75. Please find the payment details pertaining to your Credit Card Account below:

Payment received: Rs. 2380.00
Date of receipt: 11-12-2026
Payment reference no. : HGANP0ABC12345678901
Payment made towards Card no. : XXXX XXXX XXXX XX42

The payment will take upto 3 working days to be credited to your Card account. You will receive a confirmation once credited. Thank you for making a payment.

Now make a payment via RBL MyCard Mobile App in few simple steps. To know more, visit www.example.com. To Download, give a Missed call on 9000 000 001 or SMS MyCard to 5600000

You can also pay your Card outstanding using NEFT from your Bank account.
Use the following Payee details while making the payment:
Payee Name: Name as on your RBL Bank Credit Card
Payee Account Number: RBL Bank Credit Card number
Bank Name: RBL Bank
IFSC Code: RATN0CRCARD
Branch Location: NOC Goregaon, Mumbai
(Please Note: Payment will reflect on your Credit Card account in 2 working days via NEFT).
Sincerely,

RBL Bank''';

/// ICICI's card email of a bill's payment, with the whole card number, its
/// middle masked (owner, 13 Dec 2026). Scrambled digits.
const iciciCardPaymentEmail = '''
Dear Customer,	Dec 07,2026

Greetings from ICICI Bank!

We have received payment of INR 5,200.00 on your ICICI Bank Credit Card account 4000 XXXX XXXX 7781 on 07-Dec-2026.

Looking forward to more opportunities to be of service to you.

Sincerely,
ICICI Bank Credit Cards Team.''';
