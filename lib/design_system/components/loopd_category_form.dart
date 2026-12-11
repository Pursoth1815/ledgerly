import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import '../loopd_spacing.dart';
import '../loopd_typography.dart';
import 'loopd_button.dart';
import 'loopd_error_note.dart';
import 'loopd_glyph.dart';
import 'loopd_pressable.dart';

/// The square tile with a category's icon on its colour: an expense
/// category's (bright, dark icon) or a Vault category's (deep, white icon).
class LoopdCategoryTile extends StatelessWidget {
  const LoopdCategoryTile({required this.color, required this.glyph, required this.icon, this.size = 34, super.key});

  final Color color;

  /// The icon's colour on [color].
  final Color glyph;
  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: LoopdMotion.of(context).standard,
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.32)),
    child: Center(
      child: LoopdGlyph(icon, color: glyph, size: size * 0.53),
    ),
  );
}

/// New category or Edit category (mockups 10d and 10e, `CategorySheet.dc.html`):
/// a live preview, the name, the colours and the icons, then one green
/// button. One widget for expense and Vault categories; each passes its own
/// palette, icons and rules, and saves through its own engine.
class LoopdCategoryForm extends StatefulWidget {
  const LoopdCategoryForm({
    required this.palette,
    required this.colours,
    required this.icons,
    required this.glyph,
    required this.subtitle,
    required this.hint,
    required this.nameMax,
    required this.onSave,
    this.name = '',
    this.colour,
    this.icon,
    this.editing = false,
    this.fixedName = false,
    this.sameName,
    this.footer,
    super.key,
  });

  /// Every colour of this kind of category.
  final List<Color> palette;

  /// The indexes into [palette] offered, in order.
  final List<int> colours;

  /// The icons offered: key and spoken label.
  final List<(String, String)> icons;

  /// The icon's colour on a category colour.
  final Color glyph;

  /// Under the name in the preview.
  final String subtitle;

  /// The name field's hint, such as "e.g. Coffee".
  final String hint;
  final int nameMax;

  /// The category as it is; a new one starts with an empty name and the
  /// first colour and icon offered.
  final String name;
  final int? colour;
  final String? icon;

  /// Editing a saved category: the button says Save changes, and is faded
  /// until something changes.
  final bool editing;

  /// A default category keeps its name (owner, 8 Dec 2026); only its colour
  /// and icon change.
  final bool fixedName;

  /// Another category's name, if [name] (tidied) is already taken.
  final String? Function(String name)? sameName;

  /// Saves; returns what went wrong, or null once saved.
  final Future<String?> Function(String name, int colour, String icon) onSave;

  /// Under the button, such as Delete category.
  final Widget? footer;

  static const nameFieldKey = ValueKey('category-name');

  /// The note under a default category's name, which cannot change.
  static const fixedNameKey = ValueKey('category-fixed-name');

  @override
  State<LoopdCategoryForm> createState() => _LoopdCategoryFormState();
}

class _LoopdCategoryFormState extends State<LoopdCategoryForm> {
  late final _name = TextEditingController(text: widget.name);
  final _nameFocus = FocusNode(debugLabel: 'category-name');

  late int _colour = widget.colour ?? widget.colours.firstOrNull ?? 0;
  late String _icon = widget.icon ?? widget.icons.firstOrNull?.$1 ?? 'star';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _error = null));
    // A new one opens the keyboard once the sheet is fully up, rather than
    // while it slides in.
    if (!widget.editing) WidgetsBinding.instance.addPostFrameCallback((_) => _focusWhenUp());
  }

  void _focusWhenUp() {
    if (!mounted) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      _nameFocus.requestFocus();
      return;
    }
    void listener(AnimationStatus status) {
      if (!status.isCompleted) return;
      animation.removeStatusListener(listener);
      if (mounted) _nameFocus.requestFocus();
    }

    animation.addStatusListener(listener);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _name.dispose();
    super.dispose();
  }

  String get _clean => _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');

  bool get _changed => !widget.editing || widget.name != _clean || widget.colour != _colour || widget.icon != _icon;

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await widget.onSave(_clean, _colour, _icon);
    if (!mounted || error == null) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  Color _colourAt(int index) => widget.palette[index >= 0 && index < widget.palette.length ? index : 0];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = _colourAt(_colour);
    final clean = _clean;
    final same = clean.isEmpty ? null : widget.sameName?.call(clean);
    final error = same != null ? 'You already have a category called $same.' : _error;
    final ready = clean.isNotEmpty && same == null && _changed && !_saving;
    final fixedName = widget.fixedName;
    final nameBorder = BorderSide(color: fixedName ? c.line : colour, width: fixedName ? 1 : 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Preview(
                name: clean.isEmpty ? 'Category name' : clean,
                tile: LoopdCategoryTile(color: colour, glyph: widget.glyph, icon: _icon, size: 56),
                subtitle: widget.subtitle,
              ),
              const SizedBox(height: LoopdSpace.lg),
              const _Label('Name'),
              const SizedBox(height: 6),
              TextField(
                key: LoopdCategoryForm.nameFieldKey,
                controller: _name,
                focusNode: _nameFocus,
                readOnly: fixedName,
                enableInteractiveSelection: !fixedName,
                textCapitalization: TextCapitalization.words,
                inputFormatters: [LengthLimitingTextInputFormatter(widget.nameMax)],
                cursorColor: colour,
                style: LoopdType.heading.copyWith(
                  color: fixedName ? c.textSecondary : c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: LoopdType.heading.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                  filled: true,
                  fillColor: c.surfaceRaised,
                  contentPadding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LoopdRadius.inner),
                    borderSide: nameBorder,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LoopdRadius.inner),
                    borderSide: nameBorder,
                  ),
                ),
              ),
              if (fixedName) ...[
                const SizedBox(height: 6),
                Text(
                  'A default category keeps its name. You can change its colour and icon.',
                  key: LoopdCategoryForm.fixedNameKey,
                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: LoopdSpace.lg),
              const _Label('Colour'),
              const SizedBox(height: LoopdSpace.sm),
              _ColourRow(
                palette: widget.palette,
                colours: widget.colours,
                selected: _colour,
                onPick: (index) => setState(() => _colour = index),
              ),
              const SizedBox(height: LoopdSpace.lg),
              const _Label('Icon'),
              const SizedBox(height: LoopdSpace.sm),
              _IconGrid(
                icons: widget.icons,
                selected: _icon,
                colour: colour,
                glyph: widget.glyph,
                onPick: (icon) => setState(() => _icon = icon),
              ),
              if (error != null) ...[const SizedBox(height: LoopdSpace.lg), LoopdErrorNote(error)],
              const SizedBox(height: LoopdSpace.lg),
            ],
          ),
        ),
        LoopdButton(label: widget.editing ? 'Save changes' : 'Add category', onTap: ready ? _save : null),
        ?widget.footer,
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: LoopdType.caption.copyWith(color: context.colors.textMuted));
}

class _Preview extends StatelessWidget {
  const _Preview({required this.name, required this.tile, required this.subtitle});

  final String name;
  final Widget tile;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Preview, $name',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(LoopdSpace.lg),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.cardLarge)),
        child: Row(
          children: [
            tile,
            const SizedBox(width: 14),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 19),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The colours offered, eight to a row; the chosen one has a ring around it.
class _ColourRow extends StatelessWidget {
  const _ColourRow({required this.palette, required this.colours, required this.selected, required this.onPick});

  final List<Color> palette;

  /// Indexes into [palette].
  final List<int> colours;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        children: [
          for (final index in colours)
            SizedBox(
              width: constraints.maxWidth / 8,
              child: LoopdPressable(
                onTap: () => onPick(index),
                selected: index == selected,
                label: 'Colour ${index + 1}',
                child: SizedBox(
                  height: LoopdSize.minTouch,
                  child: Center(
                    child: AnimatedContainer(
                      duration: motion.quick,
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: palette[index],
                        shape: BoxShape.circle,
                        boxShadow: index == selected
                            ? [
                                // The outer ring first, then the gap over it.
                                BoxShadow(color: palette[index], spreadRadius: 5),
                                BoxShadow(color: c.surface, spreadRadius: 3),
                              ]
                            : const [],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The icons offered in six columns; the chosen one fills with the colour.
class _IconGrid extends StatelessWidget {
  const _IconGrid({
    required this.icons,
    required this.selected,
    required this.colour,
    required this.glyph,
    required this.onPick,
  });

  /// Key and spoken label.
  final List<(String, String)> icons;
  final String selected;
  final Color colour;
  final Color glyph;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = LoopdMotion.of(context);
    const gap = LoopdSpace.sm;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 5 * gap) / 6;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (key, label) in icons)
              SizedBox(
                width: width,
                child: LoopdPressable(
                  onTap: () => onPick(key),
                  selected: key == selected,
                  label: '$label icon',
                  child: AnimatedContainer(
                    duration: motion.quick,
                    height: 48,
                    decoration: BoxDecoration(
                      color: key == selected ? colour : const Color(0x00000000),
                      borderRadius: BorderRadius.circular(LoopdRadius.tile),
                      border: Border.all(color: key == selected ? colour : c.line, width: key == selected ? 1.5 : 1),
                    ),
                    child: Center(child: LoopdGlyph(key, color: key == selected ? glyph : c.textSecondary)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
