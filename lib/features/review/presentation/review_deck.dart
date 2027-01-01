import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_throw.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

/// One thing a card can do, and whether it worked.
typedef DeckAction = ({String label, Future<bool> Function() run});

/// A card told by voice to be accepted or deleted (canvas 42e), by its
/// [DeckCard.id].
typedef SpokenReview = ({String card, bool accept});

/// One card of the [ReviewDeck].
class DeckCard {
  const DeckCard({
    required this.id,
    required this.label,
    required this.paper,
    required this.child,
    this.left,
    this.right,
    this.accept,
    this.delete,
    this.onOpen,
  });

  final String id;

  /// What it is, for screen readers.
  final String label;

  /// How its small card looks.
  final BoxDecoration paper;
  final Widget child;

  /// What a slide to the left does, such as Delete.
  final DeckAction? left;

  /// What a slide to the right does, such as Save. Without it, a slide to the
  /// right opens the card with [onOpen].
  final DeckAction? right;

  /// What "accept" by voice does on a card that a slide to the right only
  /// opens, such as a card bill.
  final DeckAction? accept;

  /// What "delete" by voice does on a card that has its own buttons and no
  /// slide, such as money that came in.
  final DeckAction? delete;

  /// What a tap does; null when there is nothing to look at.
  final VoidCallback? onOpen;
}

/// The Review Inbox, one card at a time (29j; owner, 28 Dec 2026): a slide to
/// the right saves the card and one to the left deletes it, and the next one
/// comes up. The small cards on top show what is left, and a tap on one
/// brings it to the front. The handle under the card moves with it, and its
/// two ends do the same as a slide.
class ReviewDeck extends StatefulWidget {
  const ReviewDeck({required this.cards, required this.minHeight, this.takeSpoken, super.key});

  /// Never empty.
  final List<DeckCard> cards;

  /// The room kept for a card, so nothing under it moves between two cards.
  final double minHeight;

  /// Gives what was said, once: a card that Undo brings back must stay.
  final ValueGetter<SpokenReview?>? takeSpoken;

  static const leftKey = ValueKey('deck-left');
  static const rightKey = ValueKey('deck-right');
  static Key miniKey(String id) => ValueKey('deck-mini-$id');

  @override
  State<ReviewDeck> createState() => _ReviewDeckState();
}

class _ReviewDeckState extends State<ReviewDeck> with SingleTickerProviderStateMixin {
  late String _front = widget.cards.first.id;

  /// A new one for each card, so the next one never starts thrown.
  var _throw = GlobalKey<LoopdThrowState>();

  /// Those dealt with here: when Undo brings one back, it is in front.
  final _gone = <String>{};
  final _minis = ScrollController();

  /// Where the handle is: as far on its way as the card, -1 to 1.
  late final _way = AnimationController(vsync: this, lowerBound: -1, value: 0);

  static const _miniWide = 44.0;

  /// Said, and not done yet.
  SpokenReview? _spoken;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    final spoken = widget.takeSpoken?.call();
    if (spoken == null || !widget.cards.any((card) => card.id == spoken.card)) return;
    _front = spoken.card;
    _spoken = spoken;
    // Seen in front first, once the page is open.
    _wait = Timer(const Duration(milliseconds: 900), _doSpoken);
  }

  /// Throws the card as a slide does, with the same Undo. One that can't be
  /// saved as it is opens, and a question stays to be answered.
  Future<void> _doSpoken() async {
    final (card: id, :accept) = _spoken!;
    final card = widget.cards.where((card) => card.id == id).firstOrNull;
    if (_front == id && card != null) {
      if (accept || card.left != null || card.delete != null) {
        await _throw.currentState?.throwOff(right: accept);
      } else {
        card.onOpen?.call();
      }
    }
    if (mounted) setState(() => _spoken = null);
  }

  @override
  void dispose() {
    _wait?.cancel();
    _minis.dispose();
    _way.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ReviewDeck old) {
    super.didUpdateWidget(old);
    final ids = [for (final card in widget.cards) card.id];
    final before = [for (final card in old.cards) card.id];
    final back = ids.where(_gone.contains).firstOrNull;
    _gone
      ..addAll(before.where((id) => !ids.contains(id)))
      ..removeAll(ids);
    if (back != null) {
      _show(back);
    } else if (!ids.contains(_front)) {
      // The one after it takes its place, or the last one.
      final after = before.skip(before.indexOf(_front)).where(ids.contains).firstOrNull;
      _show(after ?? ids.last);
    }
  }

  void _show(String id) {
    _front = id;
    _throw = GlobalKey();
    // The handle comes back for the next card.
    _way.animateTo(0, duration: LoopdMotion.of(context).standard, curve: Curves.easeOutCubic).ignore();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_minis.hasClients) return;
      final place = widget.cards.indexWhere((card) => card.id == id);
      final to = (place + 0.5) * _miniWide - _minis.position.viewportDimension / 2;
      _minis.jumpTo(to.clamp(0, _minis.position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    final cards = widget.cards;
    final card = cards.firstWhere((card) => card.id == _front);
    final spoken = _spoken?.card == card.id ? _spoken : null;
    final accept = spoken != null && spoken.accept ? card.accept : null;
    final delete = spoken != null && !spoken.accept ? card.delete : null;
    final (left, right, open) = (card.left ?? delete, card.right ?? accept, card.onOpen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cards.length > 1)
          SizedBox(
            height: 50,
            child: Center(
              child: SingleChildScrollView(
                controller: _minis,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (i, one) in cards.indexed)
                      _Mini(
                        key: ReviewDeck.miniKey(one.id),
                        paper: one.paper,
                        label: '${one.label}. ${i + 1} of ${cards.length}',
                        isFront: one.id == _front,
                        onTap: () => setState(() => _show(one.id)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: LoopdSpace.md),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.minHeight),
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_front),
              tween: Tween(begin: 0, end: 1),
              duration: motion.sheet,
              curve: Curves.easeOutCubic,
              builder: (context, up, child) => Opacity(
                opacity: up,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - up)),
                  child: Transform.scale(scale: 0.88 + 0.12 * up, child: child),
                ),
              ),
              child: LoopdThrow(
                key: _throw,
                onLeft: left?.run,
                onRight: right?.run,
                onOpen: open,
                onMove: (way) => _way.value = way,
                // Read out as one: the card's words, and that it opens.
                child: open == null
                    ? card.child
                    : MergeSemantics(
                        child: LoopdPressable(onTap: open, pressedScale: 1, child: card.child),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        if (left == null && right == null && open == null)
          Text(
            'Answer on the card',
            textAlign: TextAlign.center,
            style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w700),
          )
        else
          _Handle(
            way: _way,
            left: left?.label,
            right: right?.label ?? (open == null ? null : 'Review'),
            opens: right == null,
            card: () => _throw.currentState!,
          ),
      ],
    );
  }
}

/// A small card for one that waits.
class _Mini extends StatelessWidget {
  const _Mini({required this.paper, required this.label, required this.isFront, required this.onTap, super.key});

  final BoxDecoration paper;
  final String label;
  final bool isFront;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final motion = LoopdMotion.of(context);
    return LoopdPressable(
      onTap: onTap,
      label: label,
      selected: isFront,
      child: SizedBox(
        width: _ReviewDeckState._miniWide,
        height: 50,
        child: Center(
          child: AnimatedScale(
            scale: isFront ? 1.25 : 1,
            duration: motion.standard,
            curve: LoopdMotion.spring,
            child: AnimatedOpacity(
              opacity: isFront ? 1 : 0.6,
              duration: motion.standard,
              child: Container(
                width: 30,
                height: 38,
                decoration: paper.copyWith(borderRadius: BorderRadius.circular(9)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The line under the card (29m; owner, 28 Dec 2026): Delete at one end, Save
/// at the other, and a handle that moves with the card. Dragging it moves the
/// card, and a tap on an end does the same as a slide.
class _Handle extends StatelessWidget {
  const _Handle({required this.way, required this.left, required this.right, required this.opens, required this.card});

  final Animation<double> way;
  final String? left;
  final String? right;

  /// The right end opens the card to review it, instead of saving it.
  final bool opens;
  final LoopdThrowState Function() card;

  static const _high = 58.0;
  static const _wide = 58.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rightColour = opens ? c.review : c.money;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) => card().drag(details),
      onHorizontalDragEnd: (details) => card().release(details),
      onHorizontalDragCancel: () => card().cancel(),
      child: Container(
        height: _high,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          color: c.surface,
          shape: StadiumBorder(side: BorderSide(color: c.line)),
        ),
        child: AnimatedBuilder(
          animation: way,
          builder: (context, _) {
            final to = way.value;
            final colour = to < 0 ? c.danger : rightColour;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: to < 0 ? Alignment.centerRight : Alignment.centerLeft,
                  end: to < 0 ? Alignment.centerLeft : Alignment.centerRight,
                  stops: const [0.3, 1],
                  colors: [
                    colour.withValues(alpha: 0),
                    colour.withValues(alpha: 0.6 * to.abs()),
                  ],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: left == null
                            ? const SizedBox.shrink()
                            : _End(
                                key: ReviewDeck.leftKey,
                                label: left!,
                                icon: Icons.delete_outline_rounded,
                                colour: c.danger,
                                isLeft: true,
                                shown: 1 + to,
                                onTap: () => card().throwOff(right: false),
                              ),
                      ),
                      const SizedBox(width: _wide),
                      Expanded(
                        child: right == null
                            ? const SizedBox.shrink()
                            : _End(
                                key: ReviewDeck.rightKey,
                                label: right!,
                                icon: opens ? Icons.arrow_forward_rounded : Icons.check_rounded,
                                colour: rightColour,
                                isLeft: false,
                                shown: 1 - to,
                                onTap: () => card().throwOff(right: true),
                              ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(_gap),
                    child: Align(
                      alignment: Alignment(to, 0),
                      child: Container(
                        width: _wide,
                        height: _high - 2 * _gap,
                        decoration: ShapeDecoration(color: c.textPrimary, shape: const StadiumBorder()),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chevron_left_rounded, size: 20, color: c.background),
                            Icon(Icons.chevron_right_rounded, size: 20, color: c.background),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One end of the [_Handle]'s line. It fades as the handle comes over it.
class _End extends StatelessWidget {
  const _End({
    required this.label,
    required this.icon,
    required this.colour,
    required this.isLeft,
    required this.shown,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color colour;
  final bool isLeft;
  final double shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sign = Icon(icon, size: 20, color: colour);
    return LoopdPressable(
      onTap: onTap,
      label: label,
      child: Opacity(
        opacity: shown.clamp(0, 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.xl),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
            child: Row(
              spacing: LoopdSpace.sm,
              children: [
                if (isLeft) sign,
                Text(
                  label,
                  style: LoopdType.label.copyWith(color: colour, fontWeight: FontWeight.w800),
                ),
                if (!isLeft) sign,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
