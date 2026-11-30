import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/payment_notices.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_dashed_button.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import '../../expenses/expenses.dart';
import 'review_parts.dart';

/// How the paste sheet closed. `app/` opens what comes next.
enum PasteResult {
  /// It waits in the Review Inbox.
  added,

  /// The expense was typed in by hand already.
  matched,

  /// Add expense myself.
  addExpense,
}

/// Opens "Paste a bank message" (mockup `PasteSms.dc.html`, S15 to S17;
/// owner, 30 Nov 2026), filled in with [text] when it was shared. Only the
/// owner opens it. Null when it was just closed.
Future<PasteResult?> showPasteSheet(BuildContext context, {String text = ''}) => showLoopdSheet<PasteResult>(
  context: context,
  builder: (_) => PasteSheet(text: text),
);

/// One sheet, in the mode its text asks for: empty, a payment found (clear
/// or not), already in Loopd, or no payment found.
///
/// The text is read as it changes, and reading saves nothing. The clipboard
/// is read only when Paste is tapped.
class PasteSheet extends ConsumerStatefulWidget {
  const PasteSheet({this.text = '', super.key});

  final String text;

  @override
  ConsumerState<PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends ConsumerState<PasteSheet> {
  late final _input = TextEditingController(text: widget.text);

  /// What [_readText] holds; null while the box is empty.
  PastedMessage? _message;
  String _readText = '';

  /// The newest text being read. It can change back before that is done.
  String _askedText = '';
  bool _adding = false;

  /// Only the newest read counts.
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _input.addListener(_onChanged);
    _read();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  // Also called when only the cursor moves.
  void _onChanged() {
    if (_input.text != _askedText) _read();
  }

  Future<void> _read() async {
    final text = _input.text;
    final turn = ++_turn;
    _askedText = text;
    final message = text.trim().isEmpty ? null : await ref.read(captureInboxEngineProvider).readPasted(text);
    if (!mounted || turn != _turn) return;
    setState(() {
      _message = message;
      _readText = text;
    });
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      showLoopdToast(context, 'Nothing to paste. Copy a message first.');
      return;
    }
    _input.text = text;
  }

  Future<void> _add() async {
    final text = _input.text;
    // Never adds something other than what is shown.
    if (_adding || text != _readText) return;
    FocusScope.of(context).unfocus();
    setState(() => _adding = true);
    try {
      final (:outcome, itemId: _) = await ref.read(captureInboxEngineProvider).addPasted(text);
      if (!mounted) return;
      switch (outcome) {
        case PasteOutcome.added:
          Navigator.of(context).pop(PasteResult.added);
        case PasteOutcome.matched:
          Navigator.of(context).pop(PasteResult.matched);
        case PasteOutcome.already:
          _show(const PastedMessage(PasteStatus.already), text);
        case PasteOutcome.none:
          _show(const PastedMessage(PasteStatus.none), text);
      }
    } on Exception {
      if (!mounted) return;
      setState(() => _adding = false);
      showLoopdToast(context, 'Could not add it. Try again.');
    }
  }

  /// Shows what adding found instead, unless the text changed meanwhile.
  void _show(PastedMessage message, String text) => setState(() {
    _adding = false;
    if (_input.text != text) return;
    _turn++;
    _message = message;
    _readText = text;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // It can arrive by SMS while the sheet is open.
    ref.listen(inboxViewProvider, (_, next) {
      if (next.hasValue && !_adding && _message != null) _read();
    });
    final message = _message;
    final item = message?.item;
    final look = item?.state == InboxState.needsLook;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Paste a bank message', style: LoopdType.title.copyWith(color: c.textPrimary)),
              ),
            ),
            LoopdRoundButton(
              icon: Icons.close_rounded,
              label: 'Close',
              size: LoopdSize.minTouch,
              background: c.surfaceRaised,
              foreground: c.textPrimary,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: LoopdSpace.lg),
        // Scrolls when it is long, so the button always shows.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MessageBox(
                  input: _input,
                  border: item == null ? c.line : (look ? c.review : c.money),
                  onPaste: _paste,
                ),
                const SizedBox(height: LoopdSpace.lg),
                Semantics(
                  liveRegion: true,
                  child: switch (message?.status) {
                    null => const _Intro(),
                    PasteStatus.found => _FoundCard(item!),
                    PasteStatus.already => const _Answer(
                      icon: Icons.check_rounded,
                      title: 'Already in Loopd',
                      text: 'Loopd has read this message before, so it isn’t added again.',
                    ),
                    PasteStatus.none => const _Answer(
                      icon: Icons.search_rounded,
                      title: 'No payment found',
                      text:
                          'OTPs, offers, reminders and failed payments are skipped. Nothing was added, and the text '
                          'isn’t kept.',
                      advice: 'If it was a payment, paste the whole message or add the expense yourself.',
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
        ...switch (message?.status) {
          null => const <Widget>[],
          PasteStatus.found => [
            const SizedBox(height: LoopdSpace.lg),
            LoopdButton(label: 'Add to Review Inbox', onTap: _adding ? null : _add),
          ],
          PasteStatus.already => [
            const SizedBox(height: LoopdSpace.lg),
            LoopdButton(label: 'Done', style: LoopdButtonStyle.outlined, onTap: () => Navigator.of(context).pop()),
          ],
          PasteStatus.none => [
            const SizedBox(height: LoopdSpace.lg),
            LoopdButton(
              label: 'Add expense myself',
              style: LoopdButtonStyle.outlined,
              onTap: () => Navigator.of(context).pop(PasteResult.addExpense),
            ),
          ],
        },
      ],
    );
  }
}

/// The message, with Paste while it is empty and Clear once it is not.
class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.input, required this.border, required this.onPaste});

  final TextEditingController input;
  final Color border;
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = LoopdType.small.copyWith(
      color: c.textPrimary,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 1.5,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, LoopdSpace.sm),
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'The bank message',
            child: TextField(
              controller: input,
              minLines: 4,
              maxLines: 5,
              keyboardType: TextInputType.multiline,
              style: style,
              cursorColor: c.textPrimary,
              // The keyboard must not learn from a bank message.
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration.collapsed(
                hintText: 'Paste one whole message here',
                hintStyle: style.copyWith(color: c.textMuted),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: ListenableBuilder(
              listenable: input,
              builder: (context, _) => input.text.isEmpty
                  ? LoopdButton(
                      label: 'Paste',
                      icon: Icons.content_paste_rounded,
                      style: LoopdButtonStyle.solid,
                      onTap: onPaste,
                    )
                  : TextButton(
                      onPressed: input.clear,
                      style: TextButton.styleFrom(
                        foregroundColor: c.textSecondary,
                        minimumSize: const Size(LoopdSize.minTouch, LoopdSize.minTouch),
                        textStyle: LoopdType.label,
                      ),
                      child: const Text('Clear'),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Note('You can also share a message’s text to Loopd from another app. It opens here, already filled in.'),
        const SizedBox(height: LoopdSpace.lg),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
          decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 18, color: c.vault),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Read on this phone only. Loopd looks at what you copied only when you tap Paste.',
                  style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What was found, as its card will look. An unclear one shows its question
/// with a dashed "?", and it is answered in Review.
class _FoundCard extends ConsumerWidget {
  const _FoundCard(this.item);

  final InboxItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final look = item.state == InboxState.needsLook;
    final accounts = [
      ...?ref.watch(accountsOfKindProvider(AccountKind.bank)).value,
      ...?ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value,
    ];
    final categories = ref.watch(expenseCategoriesProvider).value ?? const <LedgerCategory>[];
    final categoryId = item.categoryId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(LoopdSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LoopdRadius.section),
            border: Border.all(color: look ? c.review : c.line, width: look ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InboxItemHead(item: item, category: categoryId == null ? null : categoryLook(categoryId, categories)),
              const SizedBox(height: 14),
              if (look)
                _Question(lookQuestion(item, item.reasons.first))
              else
                InboxSourceStrip(
                  item: item,
                  account: accounts.where((account) => account.id == item.accountId).firstOrNull,
                ),
            ],
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        _Note(
          item.state == InboxState.notSpending
              ? 'This is not spending. It waits in the Review Inbox, to dismiss or correct.'
              : 'Nothing is saved as spending yet. It waits in the Review Inbox, like a payment from SMS.',
        ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.question);

  final String question;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: LoopdDashedBorder(c.line, LoopdRadius.inner),
      child: Padding(
        padding: const EdgeInsets.all(LoopdSpace.md),
        child: Row(
          children: [
            ExcludeSemantics(
              child: CustomPaint(
                painter: LoopdDashedBorder(c.textMuted, 6),
                child: SizedBox(
                  width: 46,
                  height: 30,
                  child: Center(
                    child: Text('?', style: LoopdType.label.copyWith(color: c.textMuted)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question, style: LoopdType.label.copyWith(color: c.textPrimary)),
                  const SizedBox(height: LoopdSpace.xxs),
                  Text(
                    'You choose in Review.',
                    style: LoopdType.caption.copyWith(color: c.review, fontWeight: FontWeight.w500),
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

/// Why there is nothing to add.
class _Answer extends StatelessWidget {
  const _Answer({required this.icon, required this.title, required this.text, this.advice});

  final IconData icon;
  final String title;
  final String text;
  final String? advice;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final advice = this.advice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(LoopdSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, size: 20, color: c.textSecondary),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16)),
                    const SizedBox(height: LoopdSpace.xs),
                    _Note(text),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (advice != null) ...[const SizedBox(height: LoopdSpace.lg), _Note(advice)],
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: LoopdType.small.copyWith(color: context.colors.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
  );
}
