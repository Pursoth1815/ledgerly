import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/capture_inbox/account_example.dart';
import '../../../core/capture_inbox/sms_scanner.dart';
import '../../../core/ledger/banks.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'short_dates.dart';

final _log = Logger('features.accounts');

/// Checks three [digits] of a new bank account against an example SMS
/// (mockups A13 and A14; owner, 1 Dec 2026). Loopd looks for one on this
/// phone first; if it finds none, or may not look, the owner can paste one.
///
/// It is optional and only a check: nothing is saved, Add works without it,
/// and the digits change only when the owner taps Use ([onUse]).
class AccountExampleBox extends ConsumerStatefulWidget {
  const AccountExampleBox({required this.bank, required this.digits, required this.onUse, super.key});

  final Bank bank;
  final String digits;
  final ValueChanged<String> onUse;

  /// Waits this long before looking, as a fourth digit may be on its way.
  static const pause = Duration(milliseconds: 400);

  @override
  ConsumerState<AccountExampleBox> createState() => _AccountExampleBoxState();
}

class _AccountExampleBoxState extends ConsumerState<AccountExampleBox> {
  /// Null while Loopd is looking.
  AccountExample? _example;
  Timer? _timer;

  /// Goes up with every change, so an older look never shows its result.
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _lookSoon();
  }

  @override
  void didUpdateWidget(AccountExampleBox old) {
    super.didUpdateWidget(old);
    if (old.digits == widget.digits && old.bank.code == widget.bank.code) return;
    final example = _example;
    if (old.bank.code == widget.bank.code &&
        example?.status == ExampleStatus.different &&
        example?.digits == widget.digits) {
      // The digits of the example just shown: it matches now.
      _turn++;
      _example = AccountExample(ExampleStatus.matches, digits: example!.digits, shown: example.shown);
      return;
    }
    _lookSoon();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _lookSoon() {
    _example = null;
    final turn = ++_turn;
    _timer?.cancel();
    _timer = Timer(AccountExampleBox.pause, () => _look(turn));
  }

  Future<void> _look(int turn) async {
    AccountExample found;
    try {
      found = await ref
          .read(smsScannerProvider)
          .findExample(bankCode: widget.bank.code, digits: widget.digits, stop: () => !mounted || turn != _turn);
    } on PlatformException catch (error, stack) {
      _log.warning('example_failed', error, stack);
      found = const AccountExample(ExampleStatus.none);
    }
    if (mounted && turn == _turn) setState(() => _example = found);
  }

  /// The clipboard is read only here, when the owner taps Paste.
  Future<void> _paste() async {
    final turn = _turn;
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (!mounted || turn != _turn) return;
    if (text == null || text.trim().isEmpty) {
      showLoopdToast(context, 'Nothing to paste. Copy a message first.', kind: LoopdToastKind.problem);
      return;
    }
    final example = checkPastedExample(text, widget.digits, bankCode: widget.bank.code, now: DateTime.now());
    setState(() => _example = example);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final example = _example;
    final (bank, digits) = (widget.bank.name, widget.digits);
    final (title, text) = switch (example?.status) {
      null => ('Looking for an example SMS…', 'Checking $bank SMS from the last 90 days.'),
      ExampleStatus.matches => (
        example?.receivedAt == null ? 'This SMS matches' : 'Example found in your SMS',
        'Loopd can read these 3 digits and match them to this account.',
      ),
      ExampleStatus.allFour => (
        '${example?.receivedAt == null ? 'This' : 'Your'} SMS shows all 4 digits',
        'If this is your account, use all 4 for a more exact match.',
      ),
      ExampleStatus.different => (
        'This SMS has different digits',
        'You entered $digits. The SMS may be for another account, so check before you change it.',
      ),
      ExampleStatus.unreadable => (
        'Loopd can’t check this SMS',
        'Paste the whole SMS. It must name $bank and show 3 or 4 account digits. You can still add the account.',
      ),
      ExampleStatus.none => (
        'Have an example SMS? (optional)',
        'Loopd found no $bank SMS ending in $digits. Copy one, then tap Paste to check it.',
      ),
      ExampleStatus.notLooked => (
        'Have an example SMS? (optional)',
        'SMS detection is off, so Loopd didn’t look. Copy an SMS from $bank, then tap Paste to check it.',
      ),
    };
    final (icon, colour, tint) = switch (example?.status) {
      ExampleStatus.matches || ExampleStatus.allFour => (Icons.check_rounded, c.money, c.moneyTint),
      ExampleStatus.different || ExampleStatus.unreadable => (Icons.priority_high_rounded, c.review, c.reviewTint),
      _ => (Icons.chat_bubble_outline_rounded, c.textSecondary, c.surfaceRaised),
    };
    final use = switch (example?.status) {
      ExampleStatus.allFour || ExampleStatus.different => example?.digits,
      _ => null,
    };
    final paste = switch (example?.status) {
      ExampleStatus.none || ExampleStatus.notLooked => 'Paste',
      ExampleStatus.different || ExampleStatus.unreadable => 'Paste another',
      _ => null,
    };
    final shown = [?example?.shown, if (example?.receivedAt case final at?) shortDay(at)].join(' · ');
    final small = LoopdType.caption.copyWith(fontWeight: FontWeight.w500);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: colour == c.review ? Border.all(color: c.review, width: 1.5) : Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, size: 20, color: colour),
                  ),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                      if (shown.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            shown,
                            style: LoopdType.code.copyWith(color: colour, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      const SizedBox(height: 3),
                      Text(text, style: small.copyWith(color: c.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (use != null || paste != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (use != null)
                  Expanded(
                    child: LoopdButton(
                      label: 'Use $use',
                      style: LoopdButtonStyle.outlined,
                      onTap: () => widget.onUse(use),
                    ),
                  ),
                if (use != null && paste != null) const SizedBox(width: LoopdSpace.sm),
                if (paste != null)
                  Expanded(
                    flex: use == null ? 1 : 2,
                    child: LoopdButton(
                      label: paste,
                      icon: Icons.content_paste_rounded,
                      style: LoopdButtonStyle.solid,
                      onTap: _paste,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text('Checked on this phone only, and not saved.', style: small.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}
