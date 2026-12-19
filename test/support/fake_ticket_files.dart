import 'dart:async';
import 'dart:typed_data';

import 'package:loopd/core/errors/app_exception.dart';
import 'package:loopd/core/platform/ticket_files.dart';
import 'package:loopd/core/travel/travel_types.dart';

/// Ticket files in memory, instead of Android's picker and Keystore.
class FakeTicketFiles implements TicketFiles {
  /// What the picker gives next: a file, or a failure to throw.
  TicketFile? picked;
  FileFailure? pickFailure;

  /// When set, picking waits for it, as encrypting a file takes a moment.
  Completer<void>? pickGate;

  /// What was shared into Loopd, taken once.
  SharedFile? shared;

  /// The pages [open] gives, or the failure it throws.
  List<Uint8List> pages = [];
  FileFailure? openFailure;

  /// The text of each PDF, by id, for [readText]; a missing one has none.
  final texts = <String, String>{};

  final opened = <String>[];
  final kept = <Set<String>>[];

  @override
  bool isAvailable = true;

  @override
  Future<TicketFile?> pick() async {
    await pickGate?.future;
    if (pickFailure case final failure?) throw FileException(failure);
    return picked;
  }

  @override
  Future<SharedFile?> takeShared() async {
    final taken = shared;
    shared = null;
    return taken;
  }

  @override
  Future<List<Uint8List>> open(TicketFile file, int widthPx) async {
    opened.add(file.id);
    if (openFailure case final failure?) throw FileException(failure);
    return pages;
  }

  @override
  Future<String?> readText(TicketFile file) async => file.kind == TicketFileKind.pdf ? texts[file.id] ?? '' : null;

  @override
  Future<void> keepOnly(Set<String> ids) async => kept.add(ids);
}
