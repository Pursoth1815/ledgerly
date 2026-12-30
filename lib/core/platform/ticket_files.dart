import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_exception.dart';
import '../security/device_auth.dart';
import '../travel/travel_types.dart';
import '../vault/vault_types.dart';
import 'platform_api.g.dart';

part 'ticket_files.g.dart';

final _log = Logger('core.files');

/// A PDF or photo shared into Loopd, already encrypted, before the owner
/// says whether it is a ticket or a document (mockup V9).
class SharedStoredFile {
  const SharedStoredFile({required this.id, required this.isPdf, required this.pages, required this.bytes, this.name});

  final String id;
  final bool isPdf;

  /// A PDF's pages; 1 for a photo.
  final int pages;

  /// The original file's size.
  final int bytes;

  /// The file's own name, such as e-ticket-24-dec.pdf, when Android gives
  /// one. Only shown, and used to fill in a document's Name box.
  final String? name;

  TicketFile get ticket => TicketFile(id: id, kind: isPdf ? TicketFileKind.pdf : TicketFileKind.image, pages: pages);

  VaultFile get document =>
      VaultFile(id: id, kind: isPdf ? VaultFileKind.pdf : VaultFileKind.image, pages: pages, bytes: bytes);
}

/// What was shared into Loopd: the file, or why it could not be kept.
typedef SharedFile = ({SharedStoredFile? file, FileFailure? failure});

/// Ticket PDFs and photos, encrypted on this phone (ADR 0010, mockups T1 and
/// T6), and a file shared into Loopd, for a ticket or the Vault (V9). The
/// bytes stay on the Kotlin side until a page is shown. Android only; Coming
/// Soon on iOS.
abstract interface class TicketFiles {
  bool get isAvailable;

  /// Android's file picker; null when nothing was picked. Throws
  /// [FileException].
  Future<TicketFile?> pick();

  /// The file shared into Loopd last, once.
  Future<SharedFile?> takeShared();

  /// A PDF's pages, or the photo, as images about [widthPx] wide. Throws
  /// [FileException].
  Future<List<Uint8List>> open(TicketFile file, int widthPx);

  /// The text of a stored PDF's pages, read on the phone (Phase 11, part
  /// 1): empty for a scan, null for a photo or when it cannot be read.
  Future<String?> readText(TicketFile file);

  /// Deletes every stored file but [ids].
  Future<void> keepOnly(Set<String> ids);
}

class PigeonTicketFiles implements TicketFiles {
  PigeonTicketFiles([FileApi? api]) : _api = api ?? FileApi();

  final FileApi _api;

  @override
  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<TicketFile?> pick() => OutsideActivity.during(() async {
    try {
      return _file(await _api.pickTicketFile());
    } on PlatformException catch (error) {
      throw FileException(FileFailure.fromCode(error.code));
    }
  });

  @override
  Future<SharedFile?> takeShared() async {
    final shared = await _api.takeSharedFile();
    if (shared == null) return null;
    final info = shared.file;
    return (
      file: info == null
          ? null
          : SharedStoredFile(
              id: info.id,
              isPdf: info.kind == 'pdf',
              pages: info.pages < 1 ? 1 : info.pages,
              bytes: info.bytes,
              name: info.name,
            ),
      failure: shared.failure == null ? null : FileFailure.fromCode(shared.failure!),
    );
  }

  @override
  Future<List<Uint8List>> open(TicketFile file, int widthPx) async {
    try {
      return await _api.openFile(file.id, widthPx);
    } on PlatformException catch (error) {
      throw FileException(FileFailure.fromCode(error.code));
    }
  }

  @override
  Future<String?> readText(TicketFile file) async {
    if (file.kind != TicketFileKind.pdf) return null;
    try {
      return await _api.readPdfText(file.id);
    } on PlatformException catch (error, stack) {
      _log.warning('read_pdf_failed', error, stack);
      // A damaged or locked PDF is typed in, like a scan.
      return null;
    }
  }

  @override
  Future<void> keepOnly(Set<String> ids) => _api.keepOnly(ids.toList());

  static TicketFile? _file(StoredFileInfo? info) => switch (info) {
    final info? => TicketFile(
      id: info.id,
      kind: info.kind == 'pdf' ? TicketFileKind.pdf : TicketFileKind.image,
      pages: info.pages < 1 ? 1 : info.pages,
    ),
    null => null,
  };
}

/// The ticket file store; replaced in tests.
@Riverpod(keepAlive: true)
TicketFiles ticketFiles(Ref ref) => PigeonTicketFiles();
