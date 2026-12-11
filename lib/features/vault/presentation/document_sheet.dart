import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/vault/vault_engine.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_round_button.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'providers/vault_providers.dart';
import 'vault_category_sheet.dart';
import 'vault_parts.dart';

/// Where a new document's file comes from.
enum VaultSource { file, camera }

/// Add a document (mockups V4 and V5, `VaultAdd.dc.html`): Choose a file or
/// Take a photo, then its name, category and expiry date. [categoryId] is
/// picked already when adding from a category ("Add to Identity"); [start]
/// opens the picker or the camera at once, as the empty Vault's buttons do;
/// [shared] is a file shared into Loopd, attached already (V9). Returns the
/// new document's id once saved.
Future<String?> showAddDocumentSheet(
  BuildContext context, {
  String? categoryId,
  VaultSource? start,
  PickedVaultFile? shared,
}) => showLoopdSheet<String>(
  context: context,
  builder: (_) => DocumentSheet(categoryId: categoryId, start: start, shared: shared),
);

/// Document details (V6): the same sheet, filled in, with Delete. Returns
/// true when the document was deleted.
Future<bool?> showDocumentDetailsSheet(BuildContext context, VaultDocument document) => showLoopdSheet<bool>(
  context: context,
  builder: (_) => DocumentSheet(editing: document),
);

class DocumentSheet extends ConsumerStatefulWidget {
  const DocumentSheet({this.editing, this.categoryId, this.start, this.shared, super.key});

  final VaultDocument? editing;
  final String? categoryId;
  final VaultSource? start;

  /// A file shared into Loopd, and its own name (V9).
  final PickedVaultFile? shared;

  static const chooseFileKey = ValueKey('vault-choose-file');
  static const takePhotoKey = ValueKey('vault-take-photo');
  static const nameKey = ValueKey('vault-document-name');
  static const expiryKey = ValueKey('vault-expiry');
  static const clearExpiryKey = ValueKey('vault-clear-expiry');
  static const newCategoryKey = ValueKey('vault-new-category');
  static const saveKey = ValueKey('vault-document-save');
  static const deleteKey = ValueKey('vault-document-delete');
  static const changeFileKey = ValueKey('vault-change-file');

  static const adding = 'Adding the document, kept encrypted…';

  @override
  ConsumerState<DocumentSheet> createState() => _DocumentSheetState();
}

class _DocumentSheetState extends ConsumerState<DocumentSheet> {
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  late VaultFile? _file = widget.editing?.file ?? widget.shared?.file;
  late String? _categoryId = widget.editing?.categoryId ?? widget.categoryId;
  late DateTime? _expires = widget.editing?.expiresOn;
  bool _busy = false;

  /// The picked file's own name, shown on its card; none for a photo.
  late String? _fileName = widget.shared?.name;

  /// What the Name box was filled in with from [_fileName], so a name the
  /// owner typed is never replaced.
  late String? _suggested = switch (widget.shared?.name) {
    final name? => documentNameFrom(name),
    null => null,
  };
  bool _saving = false;
  String? _error;

  bool get _editing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    // A shared file's own name fills in the Name box, as a picked one's does.
    if (_suggested case final name?) _name.text = name;
    _name.addListener(() => setState(() => _error = null));
    final start = widget.start;
    if (start != null) WidgetsBinding.instance.addPostFrameCallback((_) => _getFile(start));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _getFile(VaultSource source) async {
    if (_busy || !mounted) return;
    FocusScope.of(context).unfocus();
    final files = ref.read(vaultFilesProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final VaultFile? file;
      String? name;
      if (source == VaultSource.file) {
        final picked = await files.pick();
        (file, name) = (picked?.file, picked?.name);
      } else {
        file = await files.takePhoto();
      }
      if (!mounted || file == null) return;
      setState(() {
        _file = file;
        _fileName = name;
        // The file's name fills in the Name box, unless a name was typed.
        final suggestion = name == null ? null : documentNameFrom(name);
        final typed = _name.text.trim();
        if (typed.isEmpty || typed == _suggested) {
          _name.text = suggestion ?? '';
          _suggested = suggestion;
        }
      });
    } on FileException catch (error) {
      if (mounted) setState(() => _error = vaultFileFailureText(error.failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = ref.read(vaultClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _expires ?? DateTime(today.year + 1, today.month, today.day);
    // An expired document can still be kept, so past dates are allowed.
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(today.year - 30),
      lastDate: DateTime(today.year + 50, 12, 31),
      helpText: 'Expires on',
    );
    if (date == null || !mounted) return;
    setState(() => _expires = DateTime(date.year, date.month, date.day));
  }

  Future<void> _newCategory() async {
    FocusScope.of(context).unfocus();
    final id = await showVaultCategorySheet(context);
    if (id != null && mounted) setState(() => _categoryId = id);
  }

  Future<void> _save() async {
    final file = _file;
    final categoryId = _categoryId;
    if (file == null || categoryId == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final input = DocumentInput(name: _name.text, categoryId: categoryId, expiresOn: _expires);
    final vault = ref.read(vaultEngineProvider);
    try {
      final editing = widget.editing;
      final String id;
      if (editing == null) {
        id = await vault.addDocument(file, input);
      } else {
        id = editing.id;
        await vault.editDocument(id, input);
      }
      if (!mounted) return;
      final name = _name.text.trim();
      Navigator.of(context).pop(editing == null ? id : null);
      showLoopdToast(context, editing == null ? 'Saved $name to the Vault' : 'Saved $name');
    } on VaultException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (error.failure) {
          VaultFailure.badName => 'Give it a name, up to ${VaultRules.nameMax} letters.',
          VaultFailure.notFound => 'That category or document was deleted. Pick another category.',
          _ => 'This could not be saved. Try again.',
        };
      });
    }
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    await deleteVaultDocument(context, ref, widget.editing!);
    if (mounted) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final file = _file;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    _editing ? 'Document details' : 'Add a document',
                    style: LoopdType.title.copyWith(color: c.textPrimary),
                  ),
                ),
              ),
              LoopdRoundButton(
                icon: Icons.close_rounded,
                label: 'Close',
                background: c.surfaceRaised,
                foreground: c.textPrimary,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: LoopdSpace.lg),
          if (_busy) _Adding() else if (file == null) ..._choose(c) else ..._form(c, file),
        ],
      ),
    );
  }

  /// V4: where the file comes from.
  List<Widget> _choose(LoopdColors c) => [
    _SourceRow(
      key: DocumentSheet.chooseFileKey,
      icon: Icons.folder_outlined,
      title: 'Choose a file',
      text: 'A PDF or a photo on this phone, up to 20 MB',
      onTap: () => _getFile(VaultSource.file),
    ),
    const SizedBox(height: 10),
    _SourceRow(
      key: DocumentSheet.takePhotoKey,
      icon: Icons.photo_camera_outlined,
      title: 'Take a photo',
      text: 'Opens the camera; the photo is kept only in the Vault',
      onTap: () => _getFile(VaultSource.camera),
    ),
    if (_error case final error?) ...[const SizedBox(height: LoopdSpace.md), LoopdErrorNote(error)],
    const SizedBox(height: LoopdSpace.lg),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(LoopdRadius.inner)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: c.vault),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Loopd keeps an encrypted copy on this phone. The original file stays where it is.',
              style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.5),
            ),
          ),
        ],
      ),
    ),
  ];

  /// V5 and V6: the file, then name, category and expiry date.
  List<Widget> _form(LoopdColors c, VaultFile file) {
    final now = ref.watch(vaultClockProvider)();
    final categories = ref.watch(vaultCategoriesProvider).value ?? const <VaultCategory>[];
    final selected = categories.where((k) => k.id == _categoryId).firstOrNull;
    final editing = widget.editing;
    final expires = _expires;
    final ready = _name.text.trim().isNotEmpty && selected != null && !_saving;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: LoopdType.caption.copyWith(color: c.textMuted)),
    );
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
        decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(LoopdRadius.card)),
        child: Row(
          children: [
            VaultFileTile(kind: file.kind, colour: selected?.colour ?? 0),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    editing?.name ?? _fileName ?? (file.kind == VaultFileKind.pdf ? 'New PDF' : 'New photo'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.label.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      fileKindText(file),
                      fileSize(file.bytes),
                      if (editing != null) 'added ${vaultDate(editing.createdAt, now)}',
                    ].join(' · '),
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (editing == null)
              LoopdPressable(
                key: DocumentSheet.changeFileKey,
                label: 'Change the file',
                onTap: () => setState(() {
                  _file = null;
                  _error = null;
                }),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text('Change', style: LoopdType.small.copyWith(color: c.textPrimary)),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: LoopdSpace.lg),
      label('Name'),
      TextField(
        key: DocumentSheet.nameKey,
        controller: _name,
        autofocus: !_editing && _name.text.isEmpty,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(VaultRules.nameMax)],
        cursorColor: c.vault,
        style: LoopdType.heading.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          hintText: 'e.g. Passport',
          hintStyle: LoopdType.heading.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
          filled: true,
          fillColor: c.surfaceRaised,
          contentPadding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
            borderSide: BorderSide(color: c.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LoopdRadius.inner),
            borderSide: BorderSide(color: c.vault, width: 1.5),
          ),
        ),
      ),
      const SizedBox(height: LoopdSpace.lg),
      label('Category'),
      Wrap(
        spacing: LoopdSpace.sm,
        runSpacing: LoopdSpace.sm,
        children: [
          for (final k in categories)
            _CategoryChip(
              key: ValueKey('vault-category-${k.id}'),
              name: k.name,
              colour: vaultColour(k.colour),
              selected: k.id == _categoryId,
              onTap: () => setState(() => _categoryId = k.id),
            ),
          _NewCategoryChip(key: DocumentSheet.newCategoryKey, onTap: _newCategory),
        ],
      ),
      const SizedBox(height: LoopdSpace.lg),
      label('Expires · optional'),
      Row(
        children: [
          Expanded(
            child: LoopdPressable(
              key: DocumentSheet.expiryKey,
              label: expires == null ? 'Set an expiry date' : 'Expires ${vaultDate(expires, now, year: true)}',
              onTap: _pickDate,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg),
                decoration: BoxDecoration(
                  color: c.surfaceRaised,
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(LoopdRadius.inner),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 18, color: c.vault),
                    const SizedBox(width: 10),
                    Text(
                      expires == null ? 'No expiry date' : vaultDate(expires, now, year: true),
                      style: LoopdType.body.copyWith(
                        color: expires == null ? c.textMuted : c.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expires != null) ...[
            const SizedBox(width: LoopdSpace.sm),
            LoopdPressable(
              key: DocumentSheet.clearExpiryKey,
              label: 'Clear the expiry date',
              onTap: () => setState(() => _expires = null),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(LoopdRadius.inner),
                ),
                child: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
              ),
            ),
          ],
        ],
      ),
      if (expires != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.notifications_none_rounded, size: 14, color: c.textSecondary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                reminderText(expires, now)!,
                style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
      if (_error case final error?) ...[const SizedBox(height: LoopdSpace.md), LoopdErrorNote(error)],
      const SizedBox(height: LoopdSpace.xl),
      SizedBox(
        height: 56,
        child: LoopdButton(
          key: DocumentSheet.saveKey,
          label: _editing ? 'Save changes' : 'Save to Vault',
          onTap: ready ? _save : null,
        ),
      ),
      if (_editing) ...[
        const SizedBox(height: LoopdSpace.md),
        LoopdButton(
          key: DocumentSheet.deleteKey,
          label: 'Delete document',
          style: LoopdButtonStyle.danger,
          icon: Icons.delete_outline_rounded,
          onTap: _delete,
        ),
      ],
    ];
  }
}

/// Shown while a picked file or photo is encrypted into the Vault.
class _Adding extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LoopdSpace.xxl),
      child: Column(
        children: [
          SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3, color: c.vault)),
          const SizedBox(height: LoopdSpace.md),
          Text(DocumentSheet.adding, style: LoopdType.small.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.icon, required this.title, required this.text, required this.onTap, super.key});

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: title,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.vaultTint, shape: BoxShape.circle),
              child: Icon(icon, size: 22, color: c.vault),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontSize: 16)),
                  const SizedBox(height: 3),
                  Text(
                    text,
                    style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// A category to pick (V5): filled with its colour when picked.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.name,
    required this.colour,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String name;
  final Color colour;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const white = Color(0xFFFFFFFF);
    return LoopdPressable(
      onTap: onTap,
      label: name,
      selected: selected,
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 10, right: 14),
        decoration: BoxDecoration(
          color: selected ? colour : null,
          border: selected ? null : Border.all(color: c.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: selected ? white : colour, shape: BoxShape.circle),
            ),
            const SizedBox(width: LoopdSpace.sm),
            Text(name, style: LoopdType.label.copyWith(color: selected ? white : c.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _NewCategoryChip extends StatelessWidget {
  const _NewCategoryChip({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: 'New category',
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 10, right: 14),
        decoration: BoxDecoration(
          border: Border.all(color: c.vault, width: 1.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: c.vault),
            const SizedBox(width: 6),
            Text('New', style: LoopdType.label.copyWith(color: c.vault)),
          ],
        ),
      ),
    );
  }
}
