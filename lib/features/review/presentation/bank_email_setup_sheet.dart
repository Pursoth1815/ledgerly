import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/bank_emails.dart';
import '../../../core/ledger/alert_email.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/platform/platform_api.g.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';
import 'setup_parts.dart';

/// Where the bank email sheet opens.
enum BankEmailStep {
  /// E1: what is read, then Allow notification access.
  allow,

  /// E4: bank emails are on, and which addresses are read.
  on,

  /// E5: the reader did not connect when Loopd opened.
  paused,
}

/// What the owner asked for that belongs to another part of the app.
enum BankEmailSetupResult {
  /// "2 have no alert email": Accounts and cards.
  openAccounts,

  /// "Paste an email" on E5: the paste sheet.
  paste,
}

/// Opens the bank email sheet (mockup `EmailSetup.dc.html`, E1 to E5), from
/// More › Bank emails. Returns what to open next, or null.
Future<BankEmailSetupResult?> showBankEmailSetupSheet(
  BuildContext context, {
  BankEmailStep start = BankEmailStep.allow,
}) => showLoopdSheet<BankEmailSetupResult>(
  context: context,
  builder: (_) => BankEmailSetupSheet(start: start),
);

enum _Step { allow, blocked, gmail, on, paused }

/// The steps: what is read and Allow (E1), the restricted-settings guide
/// when Android blocks access (E2), Gmail's notifications set to All (E3),
/// on (E4), and paused (E5). The same parts as the SMS setup sheet.
class BankEmailSetupSheet extends ConsumerStatefulWidget {
  const BankEmailSetupSheet({this.start = BankEmailStep.allow, super.key});

  final BankEmailStep start;

  static const allowKey = ValueKey('mail-setup-allow');
  static const retryKey = ValueKey('mail-setup-retry');
  static const appInfoKey = ValueKey('mail-setup-app-info');
  static const openGmailKey = ValueKey('mail-setup-open-gmail');
  static const gmailDoneKey = ValueKey('mail-setup-gmail-done');
  static const gmailStepsKey = ValueKey('mail-setup-gmail-steps');
  static const doneKey = ValueKey('mail-setup-done');
  static const missingKey = ValueKey('mail-setup-missing');
  static const pasteKey = ValueKey('mail-setup-paste');
  static const settingsKey = ValueKey('mail-setup-settings');

  @override
  ConsumerState<BankEmailSetupSheet> createState() => _BankEmailSetupSheetState();
}

class _BankEmailSetupSheetState extends ConsumerState<BankEmailSetupSheet> {
  late _Step _step = switch (widget.start) {
    BankEmailStep.allow => _Step.allow,
    BankEmailStep.on => _Step.on,
    BankEmailStep.paused => _Step.paused,
  };
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;

  /// Android's settings were opened for access: look again on the way back.
  bool _waiting = false;

  BankEmailReader get _reader => ref.read(bankEmailReaderProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _back);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Opens Notification access, unless it is on already.
  Future<void> _allow() async {
    setState(() => _busy = true);
    if (await _reader.access() == MailAccess.granted) {
      if (mounted) {
        setState(() {
          _busy = false;
          _step = _Step.gmail;
        });
      }
      return;
    }
    _waiting = true;
    await _reader.openAccessSettings();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _back() async {
    if (!_waiting) return;
    _waiting = false;
    final granted = await _reader.access() == MailAccess.granted;
    if (!mounted) return;
    // Android refuses a build installed from a file until "Allow restricted
    // settings" is on, as for SMS (ADR 0007).
    if (_step == _Step.allow || _step == _Step.blocked) {
      setState(() => _step = granted ? _Step.gmail : _Step.blocked);
    } else if (_step == _Step.paused && granted) {
      await _readAgain();
    }
  }

  Future<void> _openSettings() async {
    _waiting = true;
    await _reader.openAccessSettings();
  }

  Future<void> _openGmail() async {
    if (!await _reader.openMailApp() && mounted) showLoopdToast(context, 'Gmail isn’t on this phone');
  }

  /// E3's Done: bank emails are on, and the tray is read at once.
  Future<void> _turnOn() async {
    setState(() => _busy = true);
    await ref.read(bankEmailsOnProvider.notifier).setOn();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = _Step.on;
    });
    await _readAgain();
  }

  Future<void> _readAgain() async {
    final read = await _reader.read();
    if (!mounted) return;
    ref.read(bankEmailStatusProvider.notifier).set(read.status);
    if (_step == _Step.paused && read.status == MailReadStatus.done) setState(() => _step = _Step.on);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, subtitle, icon, colour, tint) = switch (_step) {
      _Step.allow => (
        'Read bank emails',
        'Banks are stopping SMS for small payments. Loopd can read their alert emails from your mail app’s '
            'notifications.',
        Icons.mail_outline_rounded,
        c.money,
        c.moneyTint,
      ),
      _Step.blocked => (
        'One more step',
        'Android blocked notification access. Allow it once in Loopd’s app info, then come back.',
        Icons.lock_outline_rounded,
        c.vault,
        c.vaultTint,
      ),
      _Step.gmail => (
        'Turn on Gmail notifications',
        'Loopd can only read an email that Gmail shows as a notification.',
        Icons.notifications_none_rounded,
        c.vault,
        c.vaultTint,
      ),
      _Step.on => (
        'Bank emails are on',
        'Each payment email becomes a card in the Review Inbox when you open Loopd.',
        Icons.check_rounded,
        c.money,
        c.moneyTint,
      ),
      _Step.paused => (
        'Bank emails are paused',
        'Android hasn’t connected Loopd to your notifications since you opened it. New bank emails wait in Gmail.',
        Icons.pause_rounded,
        c.review,
        c.reviewTint,
      ),
    };
    // Scrolls on a small phone or with large text.
    return SingleChildScrollView(
      child: AnimatedSize(
        duration: LoopdMotion.of(context).standard,
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SetupHeader(icon: icon, colour: colour, tint: tint, title: title, subtitle: subtitle),
            const SizedBox(height: 18),
            ...switch (_step) {
              _Step.allow => _allowStep(c),
              _Step.blocked => _blockedStep(c),
              _Step.gmail => _gmailStep(c),
              _Step.on => _onStep(c),
              _Step.paused => _pausedStep(c),
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _allowStep(LoopdColors c) => [
    SetupBordered(
      children: [
        SetupPoint(
          icon: Icons.lock_outline_rounded,
          colour: c.vault,
          tint: c.vaultTint,
          title: 'Read on this phone only',
          line: 'Loopd never opens your mailbox and has no internet. It reads the notification Gmail shows.',
        ),
        SetupPoint(
          icon: Icons.check_rounded,
          colour: c.money,
          tint: c.moneyTint,
          title: 'Only bank alerts are read',
          line: 'Other apps, chats, OTPs and other mail are ignored at once and never kept.',
        ),
        SetupPoint(
          icon: Icons.schedule_rounded,
          colour: c.textSecondary,
          tint: c.surfaceRaised,
          title: 'Cards when you open Loopd',
          line:
              'Your phone pauses Loopd in the background, so emails wait until you open it. ₹500 and more still '
              'come live by SMS.',
        ),
      ],
    ),
    const SizedBox(height: 14),
    Text(
      'Android will say Loopd could read every notification. Loopd looks only at mail apps, and stops reading when '
      'you leave it.',
      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500, height: 1.45),
    ),
    const SizedBox(height: 18),
    LoopdButton(key: BankEmailSetupSheet.allowKey, label: 'Allow notification access', onTap: _busy ? null : _allow),
  ];

  List<Widget> _numbered(List<(String, String)> steps) => [
    for (final (i, (title, line)) in steps.indexed) ...[
      SetupStep(number: '${i + 1}', title: title, line: line),
      const SizedBox(height: 10),
    ],
  ];

  List<Widget> _blockedStep(LoopdColors c) => [
    ..._numbered(const [
      ('Tap Open app info', 'It opens Loopd’s page in your phone’s Settings.'),
      ('Tap ⋮ at the top right, then Allow restricted settings', 'Confirm with your PIN or fingerprint.'),
      ('Come back and tap Try again', 'Then turn on Loopd in Notification access.'),
    ]),
    SetupNote(
      icon: Icons.info_outline_rounded,
      colour: c.vault,
      tint: c.vaultTint,
      text:
          'If you already allowed restricted settings for SMS, Android usually doesn’t ask again and this step is '
          'skipped.',
    ),
    const SizedBox(height: 18),
    _pair(
      left: LoopdButton(
        key: BankEmailSetupSheet.retryKey,
        label: 'Try again',
        style: LoopdButtonStyle.outlined,
        onTap: _openSettings,
      ),
      right: LoopdButton(
        key: BankEmailSetupSheet.appInfoKey,
        label: 'Open app info',
        accent: c.vault,
        onTap: () {
          _waiting = true;
          _reader.openAppInfo();
        },
      ),
    ),
  ];

  List<Widget> _gmailStep(LoopdColors c) {
    final addresses = alertEmailUses(_accounts()).keys.toList();
    return [
      ..._numbered(const [
        ('Open Gmail, tap ☰, then Settings', 'Gmail’s own settings, not the phone’s.'),
        ('Tap an address below', 'Do this for each address your banks write to.'),
        (
          'Set Notifications to All',
          'With the default, Gmail showed no notification for a bank email in the test on your phone.',
        ),
      ]),
      if (addresses.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          'Your alert emails',
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final address in addresses) _AddressChip(address)]),
      ],
      const SizedBox(height: 18),
      _pair(
        left: LoopdButton(
          key: BankEmailSetupSheet.openGmailKey,
          label: 'Open Gmail',
          style: LoopdButtonStyle.outlined,
          onTap: _openGmail,
        ),
        right: LoopdButton(key: BankEmailSetupSheet.gmailDoneKey, label: 'Done', onTap: _busy ? null : _turnOn),
      ),
    ];
  }

  List<LedgerAccount> _accounts() => [
    ...?ref.watch(accountsOfKindProvider(AccountKind.bank)).value,
    ...?ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value,
  ];

  List<Widget> _onStep(LoopdColors c) {
    final accounts = _accounts();
    final uses = alertEmailUses(accounts);
    final missing = [
      for (final account in accounts)
        if (account.alertEmail == null) account,
    ];
    return [
      Text(
        'Alert emails',
        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      SetupBordered(
        children: [
          for (final MapEntry(key: address, value: users) in uses.entries)
            _SavedAddressRow(address: address, uses: users.map(_name).join(' · ')),
          if (missing.isNotEmpty)
            _MissingRow(
              key: BankEmailSetupSheet.missingKey,
              title: missing.length == 1 ? '1 has no alert email' : '${missing.length} have no alert email',
              line: [...missing.take(2).map(_name), if (missing.length > 2) '${missing.length - 2} more'].join(' · '),
              onTap: () => Navigator.of(context).pop(BankEmailSetupResult.openAccounts),
            ),
        ],
      ),
      const SizedBox(height: 14),
      SetupNote(
        icon: Icons.schedule_rounded,
        colour: c.textSecondary,
        tint: c.surfaceRaised,
        textColour: c.textSecondary,
        text:
            'If you open or clear a bank email’s notification in Gmail before you open Loopd, Loopd can’t see it. '
            'Copy the email’s text and paste it into Loopd instead.',
      ),
      const SizedBox(height: 18),
      _pair(
        left: LoopdButton(
          key: BankEmailSetupSheet.gmailStepsKey,
          label: 'Gmail steps',
          style: LoopdButtonStyle.outlined,
          onTap: () => setState(() => _step = _Step.gmail),
        ),
        right: LoopdButton(key: BankEmailSetupSheet.doneKey, label: 'Done', onTap: () => Navigator.of(context).pop()),
      ),
    ];
  }

  List<Widget> _pausedStep(LoopdColors c) => [
    ..._numbered(const [
      ('Tap Open settings, turn Loopd off, then on again', 'In Notification access.'),
      ('Still paused? Restart the phone', 'After an update in the test, only a restart fixed it.'),
    ]),
    SetupNote(
      icon: Icons.info_outline_rounded,
      colour: c.textSecondary,
      tint: c.surfaceRaised,
      textColour: c.textSecondary,
      text:
          'A bank email you open or clear in Gmail before this is fixed won’t be read. Copy its text and paste it '
          'into Loopd.',
    ),
    const SizedBox(height: 18),
    _pair(
      left: LoopdButton(
        key: BankEmailSetupSheet.pasteKey,
        label: 'Paste an email',
        style: LoopdButtonStyle.outlined,
        onTap: () => Navigator.of(context).pop(BankEmailSetupResult.paste),
      ),
      right: LoopdButton(
        key: BankEmailSetupSheet.settingsKey,
        label: 'Open settings',
        accent: c.vault,
        onTap: _openSettings,
      ),
    ),
  ];

  static String _name(LedgerAccount account) =>
      account.last4 == null ? account.nickname : '${account.nickname} ••${account.last4}';

  static Widget _pair({required Widget left, required Widget right}) => Row(
    children: [
      Expanded(child: left),
      const SizedBox(width: 10),
      Expanded(child: right),
    ],
  );
}

class _AddressChip extends StatelessWidget {
  const _AddressChip(this.address);

  final String address;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mail_outline_rounded, size: 15, color: c.textMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              address,
              overflow: TextOverflow.ellipsis,
              style: LoopdType.small.copyWith(color: c.textPrimary, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedAddressRow extends StatelessWidget {
  const _SavedAddressRow({required this.address, required this.uses});

  final String address;
  final String uses;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: '$address, $uses',
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: c.moneyTint, borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.mail_outline_rounded, size: 19, color: c.money),
                ),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.label.copyWith(color: c.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        uses,
                        style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissingRow extends StatelessWidget {
  const _MissingRow({required this.title, required this.line, required this.onTap, super.key});

  final String title;
  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LoopdPressable(
      onTap: onTap,
      label: '$title: $line. Open Accounts and cards',
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.add_rounded, size: 20, color: c.textSecondary),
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
                      style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
