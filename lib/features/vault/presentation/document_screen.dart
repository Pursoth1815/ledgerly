import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/platform/vault_files.dart';
import '../../../core/vault/vault_types.dart';
import '../../../design_system/components/loopd_error_note.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_shimmer.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import 'document_sheet.dart';
import 'providers/vault_providers.dart';
import 'share_sheet.dart';
import 'vault_parts.dart';

/// A document open (mockup V7, `VaultDoc.dc.html`): a PDF's pages, one at a
/// time with a swipe, or the photo; two fingers zoom. Details opens the same
/// sheet as Add (V6); Share hands a readable copy to the app the owner picks
/// (owner, 11 Dec 2026, in place of Export a copy).
class DocumentScreen extends StatelessWidget {
  const DocumentScreen({required this.documentId, super.key});

  final String documentId;

  static const detailsKey = ValueKey('vault-document-details');
  static const shareKey = ValueKey('vault-document-share');
  static const pagesKey = ValueKey('vault-document-pages');

  @override
  Widget build(BuildContext context) => VaultGate(child: _Body(documentId: documentId));
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.documentId});

  final String documentId;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final documentAsync = ref.watch(vaultDocumentProvider(widget.documentId));
    final document = documentAsync.value;
    final category = ref.watch(vaultCategoriesProvider).value?.where((k) => k.id == document?.categoryId).firstOrNull;
    final today = ref.watch(vaultClockProvider)();
    final subtitle = document == null
        ? ''
        : [
            ?category?.name,
            if (document.file.kind == VaultFileKind.pdf) ...[
              'PDF',
              'page ${_page + 1} of ${document.file.pages}',
            ] else
              'Photo',
          ].join(' · ');
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(LoopdSpace.gutter, LoopdSpace.xl, LoopdSpace.gutter, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  VaultBackButton(label: category == null ? 'Back' : 'Back to ${category.name}'),
                  const SizedBox(width: LoopdSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            document?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LoopdType.title.copyWith(color: c.textPrimary, fontSize: 20),
                          ),
                        ),
                        Text(
                          subtitle,
                          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  if (document != null) ...[
                    const SizedBox(width: LoopdSpace.md),
                    VaultHeaderButton(
                      key: DocumentScreen.detailsKey,
                      label: 'Details',
                      onTap: () async {
                        final deleted = await showDocumentDetailsSheet(context, document);
                        if ((deleted ?? false) && context.mounted) Navigator.of(context).maybePop().ignore();
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: LoopdSpace.lg),
              if (documentAsync.hasError)
                const LoopdErrorNote('This document could not be loaded. Go back and open it again.')
              else if (document == null && documentAsync.hasValue)
                Text('This document was deleted.', style: LoopdType.body.copyWith(color: c.textSecondary))
              else if (document != null) ...[
                if (document.expiresOn case final expires?) ...[
                  _ExpiryBanner(expires: expires, today: today),
                  const SizedBox(height: LoopdSpace.lg),
                ],
                Expanded(
                  child: DocumentFileView(
                    key: DocumentScreen.pagesKey,
                    file: document.file,
                    onPage: (page) => setState(() => _page = page),
                  ),
                ),
                const SizedBox(height: LoopdSpace.lg),
                LoopdPressable(
                  key: DocumentScreen.shareKey,
                  label: 'Share',
                  onTap: () => shareVaultDocument(context, ref, document),
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line, width: 1.5),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.share_outlined, size: 18, color: c.textPrimary),
                        const SizedBox(width: LoopdSpace.sm),
                        Text('Share', style: LoopdType.heading.copyWith(color: c.textPrimary, fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpiryBanner extends StatelessWidget {
  const _ExpiryBanner({required this.expires, required this.today});

  final DateTime expires;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final day = DateTime(today.year, today.month, today.day);
    final remind = DateTime(expires.year, expires.month, expires.day - VaultRules.remindDaysBefore);
    final expired = expires.isBefore(day);
    final text = expired
        ? 'Expired ${vaultDate(expires, today, year: true)}'
        : remind.isAfter(day)
        ? 'Expires ${vaultDate(expires, today, year: true)} · reminder on ${vaultDate(remind, today, year: true)}'
        : 'Expires ${vaultDate(expires, today, year: true)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: expired ? c.dangerTint : c.vaultTint,
        borderRadius: BorderRadius.circular(LoopdRadius.tile),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today_outlined, size: 16, color: expired ? c.danger : c.vault),
          const SizedBox(width: LoopdSpace.sm),
          Expanded(
            child: Text(
              text,
              style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// A document's PDF pages, one at a time, or its photo, opened from this
/// phone. A swipe moves between pages; two fingers zoom, and while zoomed one
/// finger moves around the page instead.
class DocumentFileView extends ConsumerStatefulWidget {
  const DocumentFileView({required this.file, this.onPage, super.key});

  final VaultFile file;
  final ValueChanged<int>? onPage;

  @override
  ConsumerState<DocumentFileView> createState() => _DocumentFileViewState();
}

class _DocumentFileViewState extends ConsumerState<DocumentFileView> {
  Future<List<Uint8List>>? _pages;
  VaultFile? _pagesFile;
  int _widthPx = 0;
  int _page = 0;
  final _zoom = TransformationController();
  bool _zoomed = false;

  Future<List<Uint8List>> _load(int widthPx) {
    if (_pages == null || widthPx != _widthPx || _pagesFile?.id != widget.file.id) {
      _widthPx = widthPx;
      _pagesFile = widget.file;
      _pages = ref.read(vaultFilesProvider).open(widget.file, widthPx);
    }
    return _pages!;
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _zoomChanged() {
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = MediaQuery.devicePixelRatioOf(context);
        // Sharp enough to zoom in twice, within Kotlin's limit.
        final widthPx = (constraints.maxWidth * ratio * 2).clamp(320, 2400).round();
        return FutureBuilder<List<Uint8List>>(
          future: _load(widthPx),
          builder: (context, snapshot) {
            final error = snapshot.error;
            if (error != null) {
              final failure = error is FileException ? error.failure : FileFailure.unreadable;
              return Align(alignment: Alignment.topCenter, child: LoopdErrorNote(vaultFileFailureText(failure)));
            }
            final pages = snapshot.data;
            if (pages == null) {
              // The page's shape shimmers while it opens (owner, 12 Dec 2026).
              return LoopdShimmer(
                label: 'Opening the document',
                child: LoopdSkeleton.card(
                  height: constraints.maxHeight.isFinite ? constraints.maxHeight : 420,
                  radius: LoopdRadius.card,
                ),
              );
            }
            final pdf = widget.file.kind == VaultFileKind.pdf;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
                    child: PageView.builder(
                      itemCount: pages.length,
                      // While zoomed, one finger moves around the page.
                      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                      onPageChanged: (page) {
                        _zoom.value = Matrix4.identity();
                        setState(() {
                          _page = page;
                          _zoomed = false;
                        });
                        widget.onPage?.call(page);
                      },
                      itemBuilder: (context, i) => InteractiveViewer(
                        transformationController: i == _page ? _zoom : null,
                        minScale: 1,
                        maxScale: 5,
                        panEnabled: _zoomed,
                        onInteractionEnd: (_) => _zoomChanged(),
                        child: Padding(
                          padding: const EdgeInsets.all(LoopdSpace.lg),
                          child: Center(
                            child: Semantics(
                              image: true,
                              label: pdf ? 'Page ${i + 1} of ${pages.length}' : 'Photo',
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFFFF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Image.memory(
                                  pages[i],
                                  fit: BoxFit.contain,
                                  cacheWidth: widthPx,
                                  gaplessPlayback: true,
                                  errorBuilder: (context, _, _) => Padding(
                                    padding: const EdgeInsets.all(LoopdSpace.lg),
                                    child: LoopdErrorNote(vaultFileFailureText(FileFailure.unreadable)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (pages.length > 1) ...[
                  const SizedBox(height: LoopdSpace.lg),
                  ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pages.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: i == _page ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _page ? c.vault : c.line,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}
