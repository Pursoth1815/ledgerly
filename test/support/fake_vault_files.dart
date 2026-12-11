import 'dart:typed_data';

import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/platform/vault_files.dart';
import 'package:loopd/core/vault/vault_types.dart';

/// The Vault's files in memory, instead of Android's picker, camera and
/// Keystore.
class FakeVaultFiles implements VaultFiles {
  /// What the picker and the camera give next: a file, or a failure to
  /// throw.
  VaultFile? picked;

  /// The picked file's own name, as Android's picker gives it.
  String? pickedName;
  VaultFile? photo;
  FileFailure? failure;

  /// The pages [open] gives, or the failure it throws.
  List<Uint8List> pages = [];
  FileFailure? openFailure;

  final calls = <String>[];
  final opened = <String>[];

  /// What Share gives back: true when the share sheet opened. The names shared.
  bool sheetOpens = true;
  FileFailure? shareFailure;
  final shares = <String>[];

  @override
  bool isAvailable = true;

  @override
  Future<PickedVaultFile?> pick() async {
    calls.add('pick');
    if (failure case final failure?) throw FileException(failure);
    final file = picked;
    return file == null ? null : (file: file, name: pickedName);
  }

  @override
  Future<VaultFile?> takePhoto() async {
    calls.add('photo');
    if (failure case final failure?) throw FileException(failure);
    return photo;
  }

  @override
  Future<List<Uint8List>> open(VaultFile file, int widthPx) async {
    opened.add(file.id);
    if (openFailure case final failure?) throw FileException(failure);
    return pages;
  }

  @override
  Future<bool> share(VaultFile file, String name) async {
    calls.add('share');
    if (shareFailure case final failure?) throw FileException(failure);
    shares.add(name);
    return sheetOpens;
  }
}
