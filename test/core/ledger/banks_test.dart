import 'package:flutter_test/flutter_test.dart';
import 'package:loopd/core/ledger/banks.dart';

/// Which bank a pasted message names (30 Nov 2026).
void main() {
  test('one listed bank, by its full or short name', () {
    expect(bankNamedIn('Rs 10 debited from HDFC Bank A/c XX8124')?.code, 'HDFCBK');
    expect(bankNamedIn('Rs 10 sent. -federal  bank')?.code, 'FEDBNK');
    expect(bankNamedIn('Rs 10 spent on your SBI Credit Card')?.code, 'SBIINB');
    expect(bankNamedIn('State Bank of India (SBI): Rs 10 debited')?.code, 'SBIINB');
  });

  test('two banks, in either order, are never chosen between', () {
    expect(bankNamedIn('Rs 10 debited from Federal Bank A/c XX2210 to HDFC Bank'), isNull);
    expect(bankNamedIn('Rs 10 debited from HDFC Bank A/c XX8124 to Federal Bank'), isNull);
  });

  test('none: another bank, a UPI id, or part of a word', () {
    for (final text in [
      'Rs 10 debited from A/c XX2210',
      'Rs 10 debited from South Indian Bank A/c XX6630',
      'Rs 10 sent to asha@sbi',
      'Rs 10 paid to SBISTORES',
      'Reply YES to confirm',
    ]) {
      expect(bankNamedIn(text), isNull, reason: text);
    }
  });

  test('each bank is listed once, and an old card name is still its bank', () {
    expect(banks.map((bank) => bank.code).toSet(), hasLength(banks.length));
    expect(bankNamed('HDFC Bank Credit Cards'), bankNamed('HDFC Bank'));
    expect(bankNamed('HDFC Bank'), isNotNull);
    expect(bankOfCode('HDFCBK')?.name, 'HDFC Bank');
  });
}
