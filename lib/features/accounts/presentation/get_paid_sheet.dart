import 'dart:async';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/upi_ids.dart';
import '../../../core/platform/shared_text.dart';
import '../../../core/settings/profile_name_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'account_look.dart';
import 'pay_card.dart';
import 'providers/accounts_providers.dart';
import 'upi_ids_sheet.dart';

final _log = Logger('features.accounts.get_paid');
const _white = Color(0xFFFFFFFF);

/// Opens Get paid (mockup `UpiQr.dc.html`, 36b to 36d, owner, 31 Dec 2026)
/// at the bank account [accountId].
Future<void> showGetPaidSheet(BuildContext context, {required String accountId}) => showLoopdSheet<void>(
  context: context,
  builder: (_) => GetPaidSheet(accountId: accountId),
);

/// "My QR", white on an opened bank account's card (36a).
class MyQrButton extends StatelessWidget {
  const MyQrButton({required this.colour, required this.onTap, super.key});

  static const height = 40.0;

  /// The card's own.
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = Color.lerp(colour, const Color(0xFF000000), 0.25)!;
    return LoopdPressable(
      onTap: onTap,
      label: 'My QR',
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(LoopdSpace.md, 0, 15, 0),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: const [BoxShadow(color: Color(0x47000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_2_rounded, size: 20, color: ink),
            const SizedBox(width: 7),
            Text(
              'My QR',
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
              style: LoopdType.label.copyWith(color: ink, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bank's card turned over with its QR; the owner's other banks are on
/// either side. A bank with no UPI ID yet asks for one on the card itself.
class GetPaidSheet extends ConsumerStatefulWidget {
  const GetPaidSheet({required this.accountId, super.key});

  final String accountId;

  static const fieldKey = ValueKey('upi-id-field');

  @override
  ConsumerState<GetPaidSheet> createState() => _GetPaidSheetState();
}

class _GetPaidSheetState extends ConsumerState<GetPaidSheet> {
  late String _accountId = widget.accountId;
  final _typed = TextEditingController();

  /// The picture of the card in front, for Share.
  final _picture = GlobalKey();

  /// Typing another ID for a bank that has one.
  bool _adding = false;
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || cleanUpiId(_typed.text) == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(upiIdBookProvider).add(_accountId, _typed.text);
      _typed.clear();
      // The QR stays on the ID picked before, so the new one is told of.
      if (_adding && mounted) showLoopdToast(context, 'UPI ID added');
      _adding = false;
      _problem = null;
    } on LedgerException catch (error) {
      _problem = error.failure == LedgerFailure.duplicateUpiId
          ? 'This UPI ID is already saved.'
          : 'This UPI ID could not be saved.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(LedgerAccount account) async {
    if (await showUpiIdsSheet(context, account: account) && mounted) setState(() => _adding = true);
  }

  Future<void> _copy(String upiId) async {
    await Clipboard.setData(ClipboardData(text: upiId));
    if (mounted) showLoopdToast(context, 'UPI ID copied');
  }

  /// The card as a picture, with its ID as text beside it (36e).
  Future<void> _share(String upiId) async {
    if (_busy) return;
    _busy = true;
    try {
      final card = _picture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await card.toImage(pixelRatio: 1080 / PayCard.width);
      final png = await image.toByteData(format: ImageByteFormat.png);
      image.dispose();
      await ref.read(shareApiProvider).sharePicture('upi-qr.png', png!.buffer.asUint8List(), upiId);
    } on Object catch (error, stack) {
      _log.warning('share_failed type=${error.runtimeType}', null, stack);
      if (mounted) showLoopdToast(context, 'Could not open the share screen', kind: LoopdToastKind.problem);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank));
    final ids = ref.watch(ownUpiIdsProvider);
    if (banks.hasError || ids.hasError) {
      return const LoopdErrorNote('Your UPI IDs could not be loaded. Close this and open it again.');
    }
    final (all, saved) = (banks.value, ids.value);
    final account = all?.where((bank) => bank.id == _accountId).firstOrNull;
    if (saved == null || account == null) return const SizedBox(height: PayCard.height);
    final typing = _adding || !saved.containsKey(_accountId);
    return SingleChildScrollView(
      clipBehavior: Clip.none,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Bar(
            onBack: _adding
                ? () => setState(() {
                    _adding = false;
                    _problem = null;
                  })
                : () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: LoopdSpace.lg),
          if (typing) ..._type(account) else ..._show(all!, saved, account),
        ],
      ),
    );
  }

  /// 36b: the ID is typed on the card itself, once.
  List<Widget> _type(LedgerAccount account) {
    final c = context.colors;
    return [
      Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: PayCard(
            account: account,
            foot: _IdField(controller: _typed, onChanged: () => setState(() => _problem = null), onDone: _save),
          ),
        ),
      ),
      const SizedBox(height: LoopdSpace.lg),
      Text(
        _problem ?? 'It is under your name in your UPI app.\nYou type it only once.',
        textAlign: TextAlign.center,
        style: LoopdType.small.copyWith(
          color: _problem == null ? c.textSecondary : c.danger,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
      ),
      const SizedBox(height: LoopdSpace.lg),
      LoopdButton(label: 'Save', onTap: _busy || cleanUpiId(_typed.text) == null ? null : _save),
    ];
  }

  /// 36c.
  List<Widget> _show(List<LedgerAccount> banks, Map<String, UpiIds> saved, LedgerAccount account) {
    final c = context.colors;
    final name = ref.watch(profileNameProvider);
    final pages = [
      for (final bank in banks)
        if (saved.containsKey(bank.id)) bank,
    ];
    final shown = saved[account.id]!.shown;
    return [
      _Deck(
        accounts: pages,
        first: pages.indexOf(account),
        onPage: (page) => setState(() => _accountId = pages[page].id),
        card: (bank) => _QrCard(
          account: bank,
          upiId: saved[bank.id]!.shown,
          name: name,
          picture: bank.id == account.id ? _picture : null,
          onPick: () => _pick(bank),
        ),
      ),
      const SizedBox(height: LoopdSpace.md),
      if (pages.length > 1) ...[
        _PageDots(count: pages.length, at: pages.indexOf(account)),
        const SizedBox(height: LoopdSpace.md),
      ],
      Row(
        children: [
          LoopdRoundButton(
            icon: Icons.copy_rounded,
            iconSize: 22,
            size: 56,
            label: 'Copy UPI ID',
            background: c.surfaceRaised,
            foreground: c.textPrimary,
            onTap: () => _copy(shown),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: LoopdButton(label: 'Share', icon: Icons.ios_share_rounded, onTap: () => _share(shown)),
          ),
        ],
      ),
    ];
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        LoopdRoundButton(
          icon: Icons.chevron_left_rounded,
          iconSize: 26,
          label: 'Back',
          background: c.surfaceRaised,
          foreground: c.textPrimary,
          onTap: onBack,
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Get paid',
              textAlign: TextAlign.center,
              style: LoopdType.heading.copyWith(color: c.textPrimary),
            ),
          ),
        ),
        const SizedBox(width: LoopdSize.minTouch),
      ],
    );
  }
}

/// The banks side by side: the one in front, and a little of its neighbours.
class _Deck extends StatefulWidget {
  const _Deck({required this.accounts, required this.first, required this.onPage, required this.card});

  final List<LedgerAccount> accounts;
  final int first;
  final ValueChanged<int> onPage;
  final Widget Function(LedgerAccount account) card;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  static const _pitch = PayCard.width + 4;
  PageController? _pages;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Past the sheet's own margins, to the screen's edges.
    final width = MediaQuery.sizeOf(context).width;
    final pages = _pages ??= PageController(
      initialPage: widget.first,
      viewportFraction: (_pitch / width).clamp(0.5, 1),
    );
    return SizedBox(
      height: PayCard.height,
      child: OverflowBox(
        maxWidth: width,
        child: PageView.builder(
          controller: pages,
          clipBehavior: Clip.none,
          onPageChanged: widget.onPage,
          itemCount: widget.accounts.length,
          itemBuilder: (context, index) {
            final account = widget.accounts[index];
            return AnimatedBuilder(
              animation: pages,
              builder: (context, card) {
                final at = pages.hasClients && pages.position.haveDimensions ? pages.page! : widget.first.toDouble();
                final away = (at - index).abs().clamp(0.0, 1.0);
                return Opacity(
                  opacity: 1 - 0.15 * away,
                  child: Transform.scale(scale: 1 - 0.1 * away, child: card),
                );
              },
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: widget.card(account)),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QrCard extends StatelessWidget {
  const _QrCard({
    required this.account,
    required this.upiId,
    required this.name,
    required this.picture,
    required this.onPick,
  });

  final LedgerAccount account;
  final String upiId;
  final String? name;

  /// Set on the card in front, the one that is shared.
  final GlobalKey? picture;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final qr = UpiQr(upiId: upiId, name: name, ink: PayCard.ink(account, context.colors));
    final who = Text(
      name ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: LoopdType.title.copyWith(color: _white, letterSpacing: -0.4),
    );
    final idStyle = LoopdType.code.copyWith(color: _white, fontSize: 15, fontWeight: FontWeight.w600);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: bankColour(account.bankName, context.colors).withValues(alpha: 0.36),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: PayCardTurn(
        side: upiId,
        front: picture != null,
        still: LoopdMotion.of(context).reduced,
        child: Stack(
          children: [
            // The picture that Share sends lies exactly under the card: the
            // same, without the button and the round corners.
            if (picture case final picture?)
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: RepaintBoundary(
                    key: picture,
                    child: PayCard(
                      account: account,
                      square: true,
                      plate: qr,
                      foot: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (name != null) ...[who, const SizedBox(height: 4)],
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(upiId, style: idStyle),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            PayCard(
              account: account,
              plate: qr,
              foot: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (name != null) ...[who, const SizedBox(height: 9)],
                  Semantics(
                    container: true,
                    child: LoopdPressable(
                      onTap: onPick,
                      label: '$upiId, all UPI IDs of this account',
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                        decoration: BoxDecoration(
                          color: const Color(0x42000000),
                          borderRadius: BorderRadius.circular(LoopdRadius.inner),
                          border: Border.all(color: const Color(0x6BFFFFFF), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(upiId, style: idStyle),
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: _white),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdField extends StatelessWidget {
  const _IdField({required this.controller, required this.onChanged, required this.onDone});

  final TextEditingController controller;
  final VoidCallback onChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final style = LoopdType.code.copyWith(color: _white, fontSize: 17, fontWeight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x42000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xBFFFFFFF), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              'Your UPI ID',
              style: LoopdType.micro.copyWith(color: _white, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 3),
          Semantics(
            label: 'Your UPI ID',
            child: TextField(
              key: GetPaidSheet.fieldKey,
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
              onChanged: (_) => onChanged(),
              onSubmitted: (_) => onDone(),
              style: style,
              cursorColor: _white,
              decoration: InputDecoration.collapsed(
                hintText: 'name@bank',
                hintStyle: style.copyWith(color: const Color(0xB3FFFFFF)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.at});

  final int count;
  final int at;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Bank ${at + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: LoopdMotion.of(context).standard,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == at ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == at ? c.textPrimary : c.textMuted.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
