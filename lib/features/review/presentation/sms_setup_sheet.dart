import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/capture_inbox_engine.dart';
import '../../../core/capture_inbox/capture_types.dart';
import '../../../core/capture_inbox/sms_scanner.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/ledger/rupees.dart';
import '../../../core/platform/platform_api.g.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_source_strip.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'providers/review_providers.dart';
import 'review_look.dart';

/// Where to go once setup is done: the Review Inbox, filtered to one bank
/// or showing all.
class SmsSetupResult {
  const SmsSetupResult({this.bankCode});

  /// The bank tapped in the summary; null opens every bank.
  final String? bankCode;
}

/// Opens the SMS setup sheet (mockup `SmsSetup.dc.html`, screens S1 to S4b),
/// opened from More › SMS detection. Returns where to go next, or null when
/// it was closed without opening the Review Inbox.
Future<SmsSetupResult?> showSmsSetupSheet(BuildContext context, {DateTime Function() clock = DateTime.now}) =>
    showLoopdSheet<SmsSetupResult>(
      context: context,
      builder: (_) => SmsSetupSheet(clock: clock),
    );

enum _Step { allow, blocked, import, done }

enum _Range { month, threeMonths, none }

/// The setup steps: allow SMS (S1), the restricted-settings guide when
/// Android refuses (S2), bringing in this month's payments (S3), and what
/// was found, by bank (S4b, chosen by the owner, 29 Nov 2026).
class SmsSetupSheet extends ConsumerStatefulWidget {
  const SmsSetupSheet({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  static const allowKey = ValueKey('sms-setup-allow');
  static const retryKey = ValueKey('sms-setup-retry');
  static const appInfoKey = ValueKey('sms-setup-app-info');
  static const bringInKey = ValueKey('sms-setup-bring-in');
  static const openKey = ValueKey('sms-setup-open');
  static const doneKey = ValueKey('sms-setup-done');

  @override
  ConsumerState<SmsSetupSheet> createState() => _SmsSetupSheetState();
}

class _SmsSetupSheetState extends ConsumerState<SmsSetupSheet> {
  _Step _step = _Step.allow;
  _Range _range = _Range.month;
  bool _busy = false;

  /// While reading: messages read and the total.
  (int, int)? _progress;
  SmsImport? _import;
  InboxView _found = const InboxView();

  SmsScanner get _scanner => ref.read(smsScannerProvider);

  DateTime? get _since {
    final now = widget.clock();
    return switch (_range) {
      _Range.month => DateTime(now.year, now.month),
      _Range.threeMonths => DateTime(now.year, now.month - 2),
      _Range.none => null,
    };
  }

  Future<void> _allow() async {
    setState(() => _busy = true);
    final access = await _scanner.requestAccess();
    if (!mounted) return;
    setState(() {
      _busy = false;
      // Android refuses a build installed from a file until "Allow
      // restricted settings" is on (ADR 0007).
      _step = access == SmsAccess.granted ? _Step.import : _Step.blocked;
    });
  }

  Future<void> _bringIn() async {
    setState(() {
      _busy = true;
      _progress = (0, 0);
    });
    final since = _since;
    final result = await _scanner.startImport(
      since: since,
      onProgress: (done, total) {
        if (mounted) setState(() => _progress = (done, total));
      },
    );
    ref.read(smsCaptureOnProvider.notifier).setOn();
    if (!mounted) return;
    if (since == null) {
      // Only new messages: nothing to show yet.
      Navigator.of(context).pop();
      return;
    }
    final found = await ref.read(captureInboxEngineProvider).viewOfBatch(result.batch);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _progress = null;
      _import = result;
      _found = found;
      _step = _Step.done;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, subtitle, icon, iconColour, iconTint) = switch (_step) {
      _Step.allow => (
        'Turn on SMS capture',
        'Loopd reads bank SMS on this phone and turns each payment into a card you confirm.',
        Icons.sms_outlined,
        c.money,
        c.moneyTint,
      ),
      _Step.blocked => (
        'One more step',
        'Android blocked SMS access. Allow it once in Loopd’s app info, then come back.',
        Icons.lock_outline_rounded,
        c.vault,
        c.vaultTint,
      ),
      _Step.import => (
        'Bring in recent payments',
        'From the SMS already on this phone.',
        Icons.download_rounded,
        c.money,
        c.moneyTint,
      ),
      _Step.done => (_foundTitle, _foundSubtitle, Icons.check_rounded, c.money, c.moneyTint),
    };
    return AnimatedSize(
      duration: LoopdMotion.of(context).standard,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: iconTint, borderRadius: BorderRadius.circular(17)),
                child: Icon(icon, size: 26, color: iconColour),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: LoopdType.title.copyWith(color: c.textPrimary)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: LoopdType.small.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...switch (_step) {
            _Step.allow => _allowStep(c),
            _Step.blocked => _blockedStep(c),
            _Step.import => _importStep(c),
            _Step.done => _doneStep(c),
          },
        ],
      ),
    );
  }

  String get _foundTitle => switch (_found.count) {
    0 => 'No new payments',
    1 => '1 payment found',
    final n => '$n payments found',
  };

  String get _foundSubtitle {
    final read = _import?.report.read ?? 0;
    final since = _since;
    final from = since == null ? '' : ', ${since.day} ${shortDay(since).split(' ').last} to today';
    return 'From ${groupIndianDigits('$read')} ${read == 1 ? 'message' : 'messages'}$from.';
  }

  List<Widget> _allowStep(LoopdColors c) => [
    _Bordered(
      children: [
        _Point(
          icon: Icons.lock_outline_rounded,
          colour: c.vault,
          tint: c.vaultTint,
          title: 'Read on this phone only',
          line: 'Loopd has no internet. Messages never leave the phone.',
        ),
        _Point(
          icon: Icons.check_rounded,
          colour: c.money,
          tint: c.moneyTint,
          title: 'Nothing is saved on its own',
          line: 'Every payment waits as a card until you press Looks Good.',
        ),
        _Point(
          icon: Icons.sms_outlined,
          colour: c.textSecondary,
          tint: c.surfaceRaised,
          title: 'OTPs and offers are skipped',
          line: 'Only payment messages are read, and OTP text is never kept.',
        ),
      ],
    ),
    const SizedBox(height: 18),
    LoopdButton(key: SmsSetupSheet.allowKey, label: 'Allow SMS access', onTap: _busy ? null : _allow),
  ];

  List<Widget> _blockedStep(LoopdColors c) => [
    for (final (n, title, line) in const [
      ('1', 'Tap Open app info', 'It opens Loopd’s page in your phone’s Settings.'),
      ('2', 'Tap ⋮ at the top right, then Allow restricted settings', 'Confirm with your PIN or fingerprint.'),
      ('3', 'Come back and tap Try again', 'Then allow SMS when Android asks.'),
    ]) ...[_NumberedStep(number: n, title: title, line: line), const SizedBox(height: 10)],
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: c.vaultTint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: c.vault),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Android asks this once for apps installed from a file, not from Play. “Allow restricted settings” only '
              'shows after this first refusal.',
              style: LoopdType.caption.copyWith(color: c.textPrimary, fontWeight: FontWeight.w500, height: 1.45),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    Row(
      children: [
        Expanded(
          child: LoopdButton(
            key: SmsSetupSheet.retryKey,
            label: 'Try again',
            style: LoopdButtonStyle.outlined,
            onTap: _busy ? null : _allow,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LoopdButton(
            key: SmsSetupSheet.appInfoKey,
            label: 'Open app info',
            accent: c.vault,
            onTap: _scanner.openAppInfo,
          ),
        ),
      ],
    ),
  ];

  List<Widget> _importStep(LoopdColors c) {
    final now = widget.clock();
    final threeStart = DateTime(now.year, now.month - 2);
    final choices = [
      (_Range.month, monthFullNames[now.month - 1], '1 ${shortDay(now).split(' ').last} to today'),
      (_Range.threeMonths, 'Last 3 months', '1 ${shortDay(threeStart).split(' ').last} to today'),
      (_Range.none, 'Only new messages', 'Nothing from before today'),
    ];
    final progress = _progress;
    return [
      Semantics(
        container: true,
        label: 'Which messages to bring in',
        child: _Bordered(
          children: [
            for (final (range, title, line) in choices)
              _RangeRow(
                title: title,
                line: line,
                selected: _range == range,
                onTap: _busy ? null : () => setState(() => _range = range),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Each payment becomes a card in the Review Inbox. Expenses you already typed in are matched, not added twice.',
        style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
      ),
      if (progress != null) ...[const SizedBox(height: 18), _Progress(done: progress.$1, total: progress.$2)],
      const SizedBox(height: 18),
      LoopdButton(
        key: SmsSetupSheet.bringInKey,
        label: _busy ? 'Reading…' : (_range == _Range.none ? 'Start with new messages' : 'Bring them in'),
        onTap: _busy ? null : _bringIn,
      ),
    ];
  }

  List<Widget> _doneStep(LoopdColors c) {
    final groups = groupByBank(_found.items);
    final pairs = _found.pairs.length;
    final banks = ref.watch(accountsOfKindProvider(AccountKind.bank)).value ?? const [];
    final cards = ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value ?? const [];
    final accounts = {
      for (final a in [...banks, ...cards]) a.id: a,
    };
    return [
      if (!_found.isEmpty) ...[
        Text('By bank', style: LoopdType.small.copyWith(color: c.textSecondary)),
        const SizedBox(height: LoopdSpace.sm),
        // The list scrolls inside the sheet when it is long, so the handle
        // and the buttons always show (owner, 29 Nov 2026).
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
          child: _Bordered(
            scrolls: true,
            children: [
              for (final group in groups)
                _BankRow(
                  group: group,
                  accounts: _accountLine(group, accounts),
                  onTap: () => Navigator.of(context).pop(SmsSetupResult(bankCode: group.code)),
                ),
              // A pair belongs to two accounts, so it is counted here and not
              // under a bank.
              if (pairs > 0)
                _PairsRow(
                  title: pairsTitle(_found.pairs),
                  count: pairs,
                  needsLook: _found.pairs.any((pair) => !pair.isSure),
                  onTap: () => Navigator.of(context).pop(const SmsSetupResult()),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
      Text(
        'Your phone may pause Loopd in the background, so a card can arrive a little after its SMS.',
        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.45),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: LoopdButton(
              key: SmsSetupSheet.doneKey,
              label: 'Done',
              style: LoopdButtonStyle.outlined,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          if (!_found.isEmpty) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                label: 'Open Review Inbox',
                excludeSemantics: true,
                button: true,
                child: LoopdButton(
                  key: SmsSetupSheet.openKey,
                  label: 'Open',
                  onTap: () => Navigator.of(context).pop(const SmsSetupResult()),
                ),
              ),
            ),
          ],
        ],
      ),
    ];
  }

  /// "Kiwi card ••4417 · Primary ••2210": the saved accounts and cards the
  /// bank's payments matched.
  static String _accountLine(BankGroup group, Map<String, LedgerAccount> accounts) {
    final names = <String>{
      for (final item in group.items)
        if (accounts[item.accountId] case final a?) '${a.nickname}${a.last4 == null ? '' : ' ••${a.last4}'}',
    };
    return names.isEmpty ? 'Not saved in Loopd yet' : names.join(' · ');
  }
}

/// Rows in one rounded box with hairlines between them.
class _Bordered extends StatelessWidget {
  const _Bordered({required this.children, this.scrolls = false});

  final List<Widget> children;
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) Divider(height: 1, thickness: 1, color: c.line),
        children[i],
      ],
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LoopdRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
      child: scrolls
          ? ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: rows)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.colour, required this.tint, required this.title, required this.line});

  final IconData icon;
  final Color colour;
  final Color tint;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 19, color: colour),
            ),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    line,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({required this.number, required this.title, required this.line});

  final String number;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.vault, shape: BoxShape.circle),
            child: Text(
              number,
              style: LoopdType.small.copyWith(color: const Color(0xFFFFFFFF), fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.label.copyWith(color: c.textPrimary, height: 1.35)),
                  const SizedBox(height: 3),
                  Text(
                    line,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({required this.title, required this.line, required this.selected, required this.onTap});

  final String title;
  final String line;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: LoopdPressable(
        onTap: onTap,
        label: '$title, $line',
        selected: selected,
        pressedScale: 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          color: selected ? c.moneyTint : null,
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? c.money : c.textMuted, width: 2),
                ),
                child: selected
                    ? Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: c.money, shape: BoxShape.circle),
                      )
                    : null,
              ),
              const SizedBox(width: LoopdSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: LoopdType.bodyStrong.copyWith(color: c.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      line,
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final share = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final percent = '${(share * 100).round()}%';
    return Semantics(
      liveRegion: true,
      label: 'Reading $done of $total messages',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Reading ${groupIndianDigits('$done')} of ${groupIndianDigits('$total')} messages',
                  style: LoopdType.small.copyWith(color: c.textPrimary),
                ),
              ),
              Text(percent, style: LoopdType.small.copyWith(color: c.textMuted)),
            ],
          ),
          const SizedBox(height: LoopdSpace.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              backgroundColor: c.surfaceRaised,
              valueColor: AlwaysStoppedAnimation(c.money),
            ),
          ),
        ],
      ),
    );
  }
}

/// Self transfers and card bills in the summary: how many were found.
class _PairsRow extends StatelessWidget {
  const _PairsRow({required this.title, required this.count, required this.needsLook, required this.onTap});

  final String title;
  final int count;
  final bool needsLook;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      pressedScale: 1,
      label: '$title, $count${needsLook ? ', some to check' : ''}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            SizedBox(width: 46, child: Icon(Icons.swap_horiz_rounded, size: 22, color: c.textSecondary)),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LoopdType.label.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 1),
                  Text(
                    'Not spending until you check',
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (needsLook) ...[
              const SizedBox(width: LoopdSpace.sm),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.review, shape: BoxShape.circle),
              ),
            ],
            const SizedBox(width: 10),
            Text(
              '$count',
              style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// One bank in the summary: its mini card, name, the accounts its payments
/// matched, an orange dot when something needs a look (owner, 29 Nov 2026:
/// a dot is enough), and the count.
class _BankRow extends StatelessWidget {
  const _BankRow({required this.group, required this.accounts, required this.onTap});

  final BankGroup group;
  final String accounts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = group.items.length;
    return LoopdPressable(
      onTap: onTap,
      pressedScale: 1,
      label: '${group.name}, $n ${n == 1 ? 'payment' : 'payments'}${group.needsLook ? ', some to check' : ''}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            LoopdMiniCard(color: group.colourIn(c)),
            const SizedBox(width: LoopdSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.name, style: LoopdType.label.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 1),
                  Text(
                    accounts,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (group.needsLook) ...[
              const SizedBox(width: LoopdSpace.sm),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.review, shape: BoxShape.circle),
              ),
            ],
            const SizedBox(width: 10),
            Text(
              '$n',
              style: LoopdType.bodyStrong.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}
