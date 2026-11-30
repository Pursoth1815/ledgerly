import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/ledger/ledger_engine.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../expenses/expenses.dart';
import 'pair_parts.dart';
import 'review_parts.dart';

/// Opens what a notification's Review is about, as it is now: the question
/// for a self transfer or card bill, or Transaction details. It may have
/// become half of a pair, or have been dealt with, since it was shown.
Future<void> openInboxItem(
  BuildContext context,
  String id, {
  required OpenReviewItem onReview,
  AddAccountAction? onAddAccount,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final view = await container.read(captureInboxEngineProvider).view();
  final pair = view.pairs.where((pair) => pair.out.id == id || pair.into?.id == id).firstOrNull;
  if (pair != null) {
    final ledger = container.read(ledgerEngineProvider);
    final accounts = [...await ledger.accounts(AccountKind.bank), ...await ledger.accounts(AccountKind.creditCard)];
    if (!context.mounted) return;
    await openPair(context, pair, {for (final account in accounts) account.id: account}, onAddAccount: onAddAccount);
    return;
  }
  if (!context.mounted) return;
  if (view.items.any((item) => item.id == id)) {
    await onReview(context, id);
  } else {
    showLoopdToast(context, 'This one was already dealt with');
  }
}
