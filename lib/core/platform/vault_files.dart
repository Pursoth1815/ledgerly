import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_exception.dart';
import '../security/device_auth.dart';
import '../vault/vault_types.dart';
import 'platform_api.g.dart';

part 'vault_files.g.dart';

/// A picked file, and its own name (such as passport-scan.pdf) when the
/// picker gives one. The name only fills in the Name box; it is not kept.
typedef PickedVaultFile = ({VaultFile file, String? name});

/// The Vault's PDFs and photos, in the same encrypted file store as ticket
/// files (ADR 0010, mockups V4 and V7). A file is encrypted as soon as it is
/// picked or taken; the bytes stay on the Kotlin side until a page is shown
/// or a copy shared. Android only; Coming Soon on iOS.
abstract interface class VaultFiles {
  bool get isAvailable;

  /// Android's file picker for a PDF or a photo; null when nothing was
  /// picked. Throws [FileException].
  Future<PickedVaultFile?> pick();

  /// The phone's camera app; null when no photo was taken. Throws
  /// [FileException].
  Future<VaultFile?> takePhoto();

  /// A PDF's pages, or the photo, as images about [widthPx] wide. Throws
  /// [FileException].
  Future<List<Uint8List>> open(VaultFile file, int widthPx);

  /// Share (owner, 11 Dec 2026, in place of Export a copy): a readable copy
  /// named [name], handed to the app picked in Android's share sheet. False
  /// when the share sheet could not open. Throws [FileException].
  Future<bool> share(VaultFile file, String name);
}

class PigeonVaultFiles implements VaultFiles {
  PigeonVaultFiles([FileApi? api]) : _api = api ?? FileApi();

  final FileApi _api;

  @override
  bool get isAvailable => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<PickedVaultFile?> pick() async {
    final (file, name) = await _stored(_api.pickTicketFile);
    return file == null ? null : (file: file, name: name);
  }

  @override
  Future<VaultFile?> takePhoto() async => (await _stored(_api.takePhoto)).$1;

  @override
  Future<List<Uint8List>> open(VaultFile file, int widthPx) async {
    try {
      return await _api.openFile(file.id, widthPx);
    } on PlatformException catch (error) {
      throw FileException(FileFailure.fromCode(error.code));
    }
  }

  @override
  Future<bool> share(VaultFile file, String name) async {
    try {
      return await _api.shareFile(file.id, name);
    } on PlatformException catch (error) {
      throw FileException(FileFailure.fromCode(error.code));
    }
  }

  /// The picker and the camera are Loopd's own errands: App lock does not
  /// count them as time away.
  static Future<(VaultFile?, String?)> _stored(Future<StoredFileInfo?> Function() call) =>
      OutsideActivity.during(() async {
        try {
          final info = await call();
          if (info == null) return (null, null);
          final file = VaultFile(
            id: info.id,
            kind: info.kind == 'pdf' ? VaultFileKind.pdf : VaultFileKind.image,
            pages: info.pages < 1 ? 1 : info.pages,
            bytes: info.bytes,
          );
          return (file, info.name);
        } on PlatformException catch (error) {
          throw FileException(FileFailure.fromCode(error.code));
        }
      });
}

/// The Vault's file store; replaced in tests.
@Riverpod(keepAlive: true)
VaultFiles vaultFiles(Ref ref) => PigeonVaultFiles();
