import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/routing/route_paths.dart';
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
import 'document_screen.dart';
import 'document_sheet.dart';
import 'providers/vault_providers.dart';
import 'vault_parts.dart';

/// Add to a category (owner, 12 Dec 2026, in place of the Add a document
/// sheet when adding from a category): a small sheet asks Take a photo or
/// Choose a file; the file then opens in the document's own page, where its
/// name can be typed and an expiry date set before Save. The category is the
/// one it was added from, so it is not asked.
Future<void> addDocumentTo(BuildContext context, VaultCategory category) async {
  final source = await showLoopdSheet<VaultSource>(
    context: context,
    title: 'Add to ${category.name}',
    builder: (_) => const _SourceChoice(),
  );
  if (source == null || !context.mounted) return;
  final files = ProviderScope.containerOf(context, listen: false).read(vaultFilesProvider);
  final VaultFile? file;
  String? name;
  try {
    if (source == VaultSource.file) {
      final picked = await files.pick();
      (file, name) = (picked?.file, picked?.name);
    } else {
      file = await files.takePhoto();
    }
  } on FileException catch (error) {
    if (context.mounted) showLoopdToast(context, vaultFileFailureText(error.failure), kind: LoopdToastKind.problem);
    return;
  }
  if (file == null || !context.mounted) return;
  final id = await Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(
      builder: (_) => NewDocumentScreen(
        file: file!,
        category: category,
        suggestedName: name == null ? null : documentNameFrom(name),
      ),
    ),
  );
  if (id != null && context.mounted) context.go(RoutePaths.vaultDocument(id, categoryId: category.id));
}

/// Take a photo or Choose a file.
class _SourceChoice extends StatelessWidget {
  const _SourceChoice();

  static const takePhotoKey = DocumentSheet.takePhotoKey;
  static const chooseFileKey = DocumentSheet.chooseFileKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget option(Key key, IconData icon, String label, String hint, VaultSource source) => Semantics(
      container: true,
      child: LoopdPressable(
        key: key,
        label: label,
        onTap: () => Navigator.of(context).pop(source),
        child: Container(
          padding: const EdgeInsets.all(LoopdSpace.lg),
          decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(LoopdRadius.card)),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: c.vaultSolid, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, size: 22, color: const Color(0xFFFFFFFF)),
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                    Text(
                      hint,
                      style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.vault),
            ],
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        option(
          takePhotoKey,
          Icons.photo_camera_outlined,
          'Take a photo',
          'With the phone’s camera',
          VaultSource.camera,
        ),
        const SizedBox(height: 10),
        option(
          chooseFileKey,
          Icons.folder_outlined,
          'Choose a file',
          'A PDF or a photo on this phone',
          VaultSource.file,
        ),
      ],
    );
  }
}

/// A new document, before it is saved (owner, 12 Dec 2026): the file as it
/// will show, its name typed at the top, and in Share's place the expiry
/// date. No Details, no Share and no floating button. Save keeps it and
/// returns its id; Back leaves it out.
class NewDocumentScreen extends ConsumerStatefulWidget {
  const NewDocumentScreen({required this.file, required this.category, this.suggestedName, super.key});

  final VaultFile file;
  final VaultCategory category;
  final String? suggestedName;

  static const nameKey = DocumentSheet.nameKey;
  static const expiryKey = DocumentSheet.expiryKey;
  static const clearExpiryKey = DocumentSheet.clearExpiryKey;
  static const saveKey = DocumentSheet.saveKey;
  static const editNameKey = ValueKey('new-document-edit-name');

  @override
  ConsumerState<NewDocumentScreen> createState() => _NewDocumentScreenState();
}

class _NewDocumentScreenState extends ConsumerState<NewDocumentScreen> {
  late final _name = TextEditingController(text: widget.suggestedName ?? '');
  final _nameFocus = FocusNode();
  DateTime? _expires;
  bool _saving = false;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _name.addListener(() {
      if (_error != null) setState(() => _error = null);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  /// The pencil: the name, ready to change, with the cursor at its end.
  void _editName() {
    _nameFocus.requestFocus();
    _name.selection = TextSelection.collapsed(offset: _name.text.length);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = ref.read(vaultClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: _expires ?? DateTime(today.year + 1, today.month, today.day),
      firstDate: DateTime(today.year - 30),
      lastDate: DateTime(today.year + 50, 12, 31),
      helpText: 'Expires on',
    );
    if (date != null && mounted) setState(() => _expires = DateTime(date.year, date.month, date.day));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Give it a name at the top, up to ${VaultRules.nameMax} letters.');
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(vaultEngineProvider)
          .addDocument(
            widget.file,
            DocumentInput(name: _name.text, categoryId: widget.category.id, expiresOn: _expires),
          );
      if (!mounted) return;
      showLoopdToast(context, 'Saved ${_name.text.trim()} to the Vault');
      Navigator.of(context).pop(id);
    } on VaultException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (error.failure) {
          VaultFailure.badName => 'Give it a name at the top, up to ${VaultRules.nameMax} letters.',
          VaultFailure.notFound => 'This category was deleted. Go back and pick another.',
          _ => 'This could not be saved. Try again.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(vaultClockProvider)();
    final file = widget.file;
    final subtitle = [
      widget.category.name,
      if (file.kind == VaultFileKind.pdf) ...['PDF', 'page ${_page + 1} of ${file.pages}'] else 'Photo',
    ].join(' · ');
    final expires = _expires;
    return Scaffold(
      // A tap anywhere else puts the keyboard away (owner, 12 Dec 2026).
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    LoopdRoundButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Back, without saving',
                      background: c.surfaceRaised,
                      foreground: c.textPrimary,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: LoopdSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            key: NewDocumentScreen.nameKey,
                            controller: _name,
                            focusNode: _nameFocus,
                            onTapOutside: (_) => _nameFocus.unfocus(),
                            autofocus: widget.suggestedName == null,
                            maxLines: 1,
                            textCapitalization: TextCapitalization.sentences,
                            inputFormatters: [LengthLimitingTextInputFormatter(VaultRules.nameMax)],
                            style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 20),
                            cursorColor: c.vault,
                            decoration: InputDecoration.collapsed(
                              hintText: 'Name this document',
                              hintStyle: LoopdType.title.copyWith(color: c.textMuted, fontSize: 20),
                            ),
                          ),
                          Text(
                            subtitle,
                            style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    LoopdPressable(
                      key: NewDocumentScreen.editNameKey,
                      label: 'Change the name',
                      onTap: _editName,
                      child: SizedBox.square(
                        dimension: LoopdSize.minTouch,
                        child: Icon(Icons.edit_outlined, size: 18, color: c.textMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LoopdSpace.lg),
                Expanded(
                  child: DocumentFileView(file: file, onPage: (page) => setState(() => _page = page)),
                ),
                const SizedBox(height: LoopdSpace.lg),
                if (_error case final error?) ...[LoopdErrorNote(error), const SizedBox(height: LoopdSpace.md)],
                // In Share's place: the expiry date.
                LoopdPressable(
                  key: NewDocumentScreen.expiryKey,
                  label: expires == null ? 'Add an expiry date' : 'Expires ${vaultDate(expires, today, year: true)}',
                  onTap: _pickDate,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.only(left: LoopdSpace.xl, right: LoopdSpace.sm),
                    decoration: BoxDecoration(
                      color: expires == null ? null : c.vaultTint,
                      border: Border.all(color: expires == null ? c.line : c.vault, width: 1.5),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 18, color: expires == null ? c.textPrimary : c.vault),
                        const SizedBox(width: LoopdSpace.sm),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                expires == null
                                    ? 'Add an expiry date'
                                    : 'Expires ${vaultDate(expires, today, year: true)}',
                                style: LoopdType.bodyStrong.copyWith(color: c.textPrimary),
                              ),
                              if (expires != null)
                                Text(
                                  reminderText(expires, today) ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LoopdType.caption.copyWith(
                                    color: c.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (expires != null)
                          LoopdRoundButton(
                            key: NewDocumentScreen.clearExpiryKey,
                            icon: Icons.close_rounded,
                            iconSize: 16,
                            size: 40,
                            label: 'No expiry date',
                            background: const Color(0x00000000),
                            foreground: c.textMuted,
                            onTap: () => setState(() => _expires = null),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: LoopdSpace.md),
                LoopdButton(
                  key: NewDocumentScreen.saveKey,
                  label: 'Save to ${widget.category.name}',
                  accent: c.vaultSolid,
                  onTap: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
