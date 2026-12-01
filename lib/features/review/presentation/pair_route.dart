import 'package:flutter/material.dart';

import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/own_name.dart';
import '../../../core/ledger/banks.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';

/// From one bank to the other, with an arrow between them (owner, 30 Nov
/// 2026). It takes the place of a payment's bank strip. When the message
/// names only a person, that name stands where the second bank would. A card
/// bill that names no card has a dashed "?" there.
class PairRoute extends StatelessWidget {
  const PairRoute({required this.pair, required this.accounts, super.key}) : asking = false, picked = null;

  /// In the sheet that asks where the money went (S12 and S13): a dashed "?"
  /// until the owner has [picked] an account or card.
  const PairRoute.asking({required this.pair, required this.accounts, required this.picked, super.key}) : asking = true;

  final InboxPair pair;
  final Map<String, LedgerAccount> accounts;
  final bool asking;
  final LedgerAccount? picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final into = pair.into;
    final from = _End.bank(pair.out, accounts, c);
    final picked = this.picked;
    final to = into != null
        ? _End.bank(into, accounts, c)
        : picked != null
        ? _End.account(picked, c)
        : pair.kind == PairKind.cardBill
        ? const _End.unknown('Which card?')
        : asking
        ? const _End.unknown('Which bank?')
        : _End.person(pair.out.payee ?? 'You', pair.nameMatch);
    return _Route(from: from, to: to);
  }
}

/// From the bank to the person who was paid, in "Lent or expense?" (L5).
class PersonRoute extends StatelessWidget {
  const PersonRoute({required this.item, required this.account, super.key});

  final InboxItem item;
  final LedgerAccount? account;

  @override
  Widget build(BuildContext context) => _Route(
    from: _End.bank(item, {?account?.id: ?account}, context.colors),
    to: _End(title: item.payee ?? 'Someone', isLending: true),
  );
}

class _Route extends StatelessWidget {
  const _Route({required this.from, required this.to});

  final _End from;
  final _End to;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'From ${from.spoken} to ${to.spoken}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md, vertical: 14),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
        // From the top, so both ends line up whatever each one says.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _RouteEnd(label: 'From', end: from),
            ),
            Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.only(top: 17),
              decoration: BoxDecoration(color: c.buttonFill, shape: BoxShape.circle),
              child: Icon(Icons.arrow_forward_rounded, size: 22, color: c.onButton),
            ),
            Expanded(
              child: _RouteEnd(label: 'To', end: to),
            ),
          ],
        ),
      ),
    );
  }
}

/// One end of the route: a bank account or card, or a person.
class _End {
  const _End({required this.title, this.subtitle, this.colour, this.last4, this.isLending = false}) : isUnknown = false;

  /// Not known yet: the owner is asked.
  const _End.unknown(this.title) : subtitle = null, colour = null, last4 = null, isLending = false, isUnknown = true;

  factory _End.bank(InboxItem half, Map<String, LedgerAccount> accounts, LoopdColors c) {
    final account = accounts[half.accountId];
    final last4 = account?.last4 ?? half.last4;
    if (account == null) {
      // Not saved in Loopd yet: the bank is known from who sent the message.
      final bank = bankOfCode(half.senderCode ?? '');
      return _End(
        title: bank?.name ?? half.senderCode ?? 'Account',
        colour: bank == null ? c.cardBlank : Color(bank.colour),
        last4: last4,
      );
    }
    return _End.account(account, c, last4: last4);
  }

  factory _End.account(LedgerAccount account, LoopdColors c, {String? last4}) => _End(
    title: account.nickname,
    // A blank nickname falls back to the bank's name; say it once.
    subtitle: account.bankName == account.nickname ? null : account.bankName,
    colour: bankColour(account.bankName, c),
    last4: last4 ?? account.last4,
  );

  factory _End.person(String name, NameMatch match) =>
      _End(title: name, subtitle: match == NameMatch.full ? 'Matches your name' : 'Part of your name');

  final String title;
  final String? subtitle;

  /// The bank's colour; null for a person.
  final Color? colour;
  final String? last4;
  final bool isUnknown;

  /// Amber instead of orange: the question is not whether it is the owner.
  final bool isLending;

  String get spoken => [title, ?last4, ?subtitle].join(' ');
}

class _RouteEnd extends StatelessWidget {
  const _RouteEnd({required this.label, required this.end});

  final String label;
  final _End end;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget line(String text, TextStyle style, {int lines = 1}) =>
        Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: style);
    final colour = end.colour;
    return Column(
      children: [
        line(label, LoopdType.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        if (colour != null)
          LoopdMiniCard(color: colour, lastFour: end.last4)
        else if (end.isUnknown)
          CustomPaint(
            painter: LoopdDashedBorder(c.review, 6),
            child: SizedBox(
              width: 46,
              height: 30,
              child: Center(
                child: Text('?', style: LoopdType.label.copyWith(color: c.review)),
              ),
            ),
          )
        else
          Container(
            width: 46,
            height: 30,
            decoration: BoxDecoration(
              color: end.isLending ? c.lendingTint : c.reviewTint,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(Icons.person_outline_rounded, size: 20, color: end.isLending ? c.lending : c.review),
          ),
        const SizedBox(height: 6),
        line(end.title, LoopdType.label.copyWith(color: c.textPrimary), lines: 2),
        if (end.subtitle case final subtitle?)
          line(
            subtitle,
            LoopdType.caption.copyWith(color: colour == null ? c.review : c.textSecondary, fontWeight: FontWeight.w500),
          ),
      ],
    );
  }
}
