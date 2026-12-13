import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/capture_inbox/bank_mailboxes.dart';
import '../../../core/ledger/ledger_types.dart';
import '../../../core/settings/bank_mailbox_setting.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_setup_parts.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';
import '../../accounts/accounts.dart';

/// Where to go once the Bank emails sheet closes.
enum BankEmailResult {
  /// "2 have no alert email": Accounts and cards, to add one.
  openAccounts,
}

/// Opens the Bank emails sheet from More (round 30, mockup
/// `EmailSetup.dc.html`, screens E7 to E11): connect each alert email's
/// Gmail with an app password, see how each mailbox's last check went,
/// Check now, and disconnect. Personal build only (ADR 0019).
Future<BankEmailResult?> showBankEmailSheet(BuildContext context, {DateTime Function() clock = DateTime.now}) {
  // An alert email may have been added in Accounts since the list was read.
  ProviderScope.containerOf(context, listen: false).invalidate(mailboxViewsProvider);
  return showLoopdSheet<BankEmailResult>(
    context: context,
    builder: (_) => BankEmailSheet(clock: clock),
  );
}

/// The sheet's screens: the mailboxes (E7 before any is connected, E10
/// after), connecting one (E8, E9) and one connected mailbox (E11).
sealed class _Screen {
  const _Screen();
}

class _List extends _Screen {
  const _List();
}

class _Connect extends _Screen {
  const _Connect(this.address);
  final String address;
}

class _Mailbox extends _Screen {
  const _Mailbox(this.address);
  final String address;
}

class BankEmailSheet extends ConsumerStatefulWidget {
  const BankEmailSheet({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  static ValueKey<String> connectKey(String address) => ValueKey('bank-email-connect-$address');
  static ValueKey<String> mailboxKey(String address) => ValueKey('bank-email-mailbox-$address');
  static const codeKey = ValueKey('bank-email-code');
  static const showCodeKey = ValueKey('bank-email-show-code');
  static const googleKey = ValueKey('bank-email-google');
  static const connectButtonKey = ValueKey('bank-email-connect-button');
  static const checkNowKey = ValueKey('bank-email-check-now');
  static const doneKey = ValueKey('bank-email-done');
  static const newPasswordKey = ValueKey('bank-email-new-password');
  static const disconnectKey = ValueKey('bank-email-disconnect');
  static const missingKey = ValueKey('bank-email-missing');

  @override
  ConsumerState<BankEmailSheet> createState() => _BankEmailSheetState();
}

class _BankEmailSheetState extends ConsumerState<BankEmailSheet> {
  _Screen _screen = const _List();
  final _code = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  bool _checking = false;

  /// Why the last Connect failed, and the code it failed with: Connect stays
  /// faded until the code is changed (E9).
  ConnectOutcome? _problem;
  String? _failedCode;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String get _typed => _code.text.replaceAll(RegExp(r'\s'), '');

  void _go(_Screen screen) => setState(() {
    _screen = screen;
    _problem = null;
    _failedCode = null;
    _code.clear();
    _hidden = true;
  });

  Future<void> _connect(String address) async {
    final code = _typed;
    setState(() => _busy = true);
    final outcome = await ref.read(mailboxViewsProvider.notifier).connect(address, code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome == ConnectOutcome.connected) {
      _go(const _List());
      showLoopdToast(context, 'Connected. Pull Today down to check for new bank emails');
      return;
    }
    setState(() {
      _problem = outcome;
      _failedCode = code;
    });
  }

  Future<void> _checkNow() async {
    setState(() => _checking = true);
    final report = await ref.read(mailboxViewsProvider.notifier).check();
    if (!mounted) return;
    setState(() => _checking = false);
    final views = ref.read(mailboxViewsProvider).value ?? const [];
    final trouble = views.any((view) => view.connected && view.mailbox!.trouble != null);
    showLoopdToast(context, switch (report.added) {
      _ when trouble && report.added == 0 => 'A mailbox couldn’t be checked',
      0 => 'No new bank emails',
      1 => '1 new card in the Review Inbox',
      final n => '$n new cards in the Review Inbox',
    }, kind: LoopdToastKind.problem);
  }

  Future<void> _disconnect(String address) async {
    await ref.read(mailboxViewsProvider.notifier).disconnect(address);
    if (!mounted) return;
    _go(const _List());
    showLoopdToast(context, 'Disconnected $address', kind: LoopdToastKind.deleted);
  }

  @override
  Widget build(BuildContext context) {
    final views = ref.watch(mailboxViewsProvider).value ?? const <MailboxView>[];
    final accounts = [
      ...ref.watch(accountsOfKindProvider(AccountKind.bank)).value ?? const <LedgerAccount>[],
      ...ref.watch(accountsOfKindProvider(AccountKind.creditCard)).value ?? const <LedgerAccount>[],
    ];
    final missing = accounts.where((account) => account.alertEmail == null).toList();
    final screen = _screen;
    // Scrolls on a short screen, and above the keyboard while the app
    // password is typed.
    // Back from connecting or a mailbox returns to the list, as in the
    // mockup, which has no back arrow; back from the list closes the sheet.
    return PopScope(
      canPop: screen is _List,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(const _List());
      },
      child: SingleChildScrollView(
        child: AnimatedSize(
          duration: LoopdMotion.of(context).standard,
          alignment: Alignment.topCenter,
          child: switch (screen) {
            _List() => _listScreen(context, views, missing),
            _Connect(:final address) => _connectScreen(context, address),
            _Mailbox(:final address) => _mailboxScreen(
              context,
              views.where((view) => view.address == address).firstOrNull,
            ),
          },
        ),
      ),
    );
  }

  // --- E7 and E10 ----------------------------------------------------------

  Widget _listScreen(BuildContext context, List<MailboxView> views, List<LedgerAccount> missing) {
    final c = context.colors;
    final on = views.any((view) => view.connected);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (on)
          _Header(
            icon: Icons.check_rounded,
            colour: c.money,
            tint: c.moneyTint,
            title: 'Bank emails are on',
            subtitle:
                'Loopd checks Gmail each time you open it. Each new bank email becomes a card in the Review Inbox.',
          )
        else ...[
          _Header(
            icon: Icons.mail_outline_rounded,
            colour: c.money,
            tint: c.moneyTint,
            title: 'Bank emails',
            subtitle:
                'Banks are stopping SMS for small payments. Loopd can fetch their alert emails from your Gmail when '
                'you open it, and each payment becomes a card to confirm.',
          ),
          const SizedBox(height: 18),
          SetupBordered(
            children: [
              SetupPoint(
                icon: Icons.lock_outline_rounded,
                colour: c.vault,
                tint: c.vaultTint,
                title: 'Read-only',
                line: 'Loopd never marks an email read, moves or deletes it, or sends anything.',
              ),
              SetupPoint(
                icon: Icons.filter_alt_outlined,
                colour: c.money,
                tint: c.moneyTint,
                title: 'Only your banks’ alerts',
                line: 'Loopd asks Gmail only for mail from your banks. Other mail is never downloaded.',
              ),
              SetupPoint(
                icon: Icons.schedule_rounded,
                colour: c.textSecondary,
                tint: c.surfaceRaised,
                title: 'New emails only',
                line:
                    'Emails from before you connect are skipped, so nothing comes twice. Loopd checks when you open '
                    'it, never in the background.',
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(on ? 'Mailboxes' : 'Your alert emails', style: LoopdType.small.copyWith(color: c.textSecondary)),
        ),
        const SizedBox(height: LoopdSpace.sm),
        SetupBordered(
          children: [
            for (final view in views)
              _MailboxRow(
                view: view,
                status: _statusOf(view),
                checking: _checking && view.connected,
                onOpen: view.connected && !view.needsPassword ? () => _go(_Mailbox(view.address)) : null,
                onConnect: () => _go(_Connect(view.address)),
              ),
            if (missing.isNotEmpty || views.isEmpty) _MissingRow(missing: missing),
          ],
        ),
        if (on) ...[
          const SizedBox(height: 18),
          _Note(
            icon: Icons.schedule_rounded,
            text:
                'Nothing is fetched while Loopd is closed. A payment of ₹500 or more still comes live by SMS, and its '
                'email is kept as a copy of the same card.',
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: LoopdButton(
                  key: BankEmailSheet.checkNowKey,
                  tight: true,
                  label: _checking ? 'Checking…' : 'Check now',
                  style: LoopdButtonStyle.outlined,
                  onTap: _checking ? null : _checkNow,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LoopdButton(
                  key: BankEmailSheet.doneKey,
                  label: 'Done',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// The line under a mailbox's address (E7, E10).
  ({String text, bool warn}) _statusOf(MailboxView view) {
    final users = _usersLine(view.users);
    final mailbox = view.mailbox;
    if (mailbox == null) return (text: 'Not connected · $users', warn: false);
    if (!view.hasPassword) return (text: 'Needs its app password again · $users', warn: true);
    if (mailbox.trouble == MailboxTrouble.password) return (text: 'App password stopped working · $users', warn: true);
    final checked = mailbox.checkedAt == null ? 'Not checked yet' : 'Checked ${_ago(mailbox.checkedAt!)}';
    return switch (mailbox.trouble) {
      MailboxTrouble.offline => (text: 'No internet at the last check · $checked', warn: false),
      MailboxTrouble.failed => (text: 'Couldn’t check last time · $checked', warn: false),
      _ => (text: '$checked · $users', warn: false),
    };
  }

  String _ago(DateTime when) {
    final gap = widget.clock().difference(when);
    if (gap.inMinutes < 1) return 'just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
    if (gap.inHours < 24) return '${gap.inHours} h ago';
    final days = gap.inDays;
    return days == 1 ? 'yesterday' : '$days days ago';
  }

  // --- E8 and E9 -----------------------------------------------------------

  Widget _connectScreen(BuildContext context, String address) {
    final c = context.colors;
    final problem = _problem;
    final changed = _failedCode == null || _typed != _failedCode;
    final ready = _typed.length == 16 && changed && !_busy;
    final error = switch (problem) {
      ConnectOutcome.wrongPassword => (
        'Gmail didn’t accept this app password.',
        'Check you copied all 16 letters, or make a new one.',
      ),
      ConnectOutcome.notAllowed => (
        'This account can’t use app passwords.',
        'Turn on 2-Step Verification in your Google Account. Work accounts and Advanced Protection may not allow them.',
      ),
      ConnectOutcome.offline => ('No internet.', 'Try again when the phone is online. Nothing was saved.'),
      ConnectOutcome.failed => ('Gmail couldn’t be reached.', 'Try again in a minute. Nothing was saved.'),
      ConnectOutcome.connected || null => null,
    };
    final fieldColour = error != null ? c.danger : c.vault;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(icon: Icons.key_rounded, colour: c.vault, tint: c.vaultTint, title: 'Connect Gmail', subtitle: address),
        const SizedBox(height: 18),
        for (final (n, title, line) in [
          (
            '1',
            'Tap Open Google Account, then App passwords',
            'Pick $address if Google asks. It asks you to turn on 2-Step Verification first if it’s off.',
          ),
          ('2', 'Name it Loopd and tap Create', 'Google shows a 16-letter code once.'),
          (
            '3',
            'Copy the code and paste it below',
            'It isn’t your Google password. It only lets Loopd read this mailbox.',
          ),
        ]) ...[SetupStep(number: n, title: title, line: line), const SizedBox(height: 10)],
        const SizedBox(height: LoopdSpace.sm),
        Text('App password', style: LoopdType.small.copyWith(color: c.textSecondary)),
        const SizedBox(height: LoopdSpace.sm),
        Container(
          height: 56,
          padding: const EdgeInsets.only(left: LoopdSpace.lg, right: 6),
          decoration: BoxDecoration(
            color: c.surfaceRaised,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: fieldColour, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: BankEmailSheet.codeKey,
                  controller: _code,
                  obscureText: _hidden,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => ready ? _connect(address) : null,
                  style: LoopdType.code.copyWith(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
                  cursorColor: fieldColour,
                  decoration: InputDecoration.collapsed(
                    hintText: 'abcd efgh ijkl mnop',
                    hintStyle: LoopdType.code.copyWith(color: c.textMuted, fontSize: 17),
                  ).copyWith(semanticCounterText: ''),
                ),
              ),
              Semantics(
                button: true,
                label: _hidden ? 'Show app password' : 'Hide app password',
                child: LoopdPressable(
                  key: BankEmailSheet.showCodeKey,
                  onTap: () => setState(() => _hidden = !_hidden),
                  label: _hidden ? 'Show app password' : 'Hide app password',
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 21,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: LoopdSpace.sm),
          Semantics(
            liveRegion: true,
            container: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.warning_amber_rounded, size: 17, color: c.danger),
                ),
                const SizedBox(width: LoopdSpace.sm),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${error.$1} ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: error.$2),
                      ],
                    ),
                    style: LoopdType.small.copyWith(color: c.danger, fontWeight: FontWeight.w500, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        _Note(
          icon: Icons.lock_outline_rounded,
          text:
              'Kept locked on this phone with Loopd’s other keys, never in a backup. Removing it in your Google '
              'Account stops Loopd at once.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: LoopdButton(
                key: BankEmailSheet.googleKey,
                tight: true,
                label: 'Open Google Account',
                style: LoopdButtonStyle.outlined,
                onTap: () => ref.read(bankMailboxesProvider).openAppPasswords(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LoopdButton(
                key: BankEmailSheet.connectButtonKey,
                label: _busy ? 'Connecting…' : 'Connect',
                onTap: ready ? () => _connect(address) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- E11 -----------------------------------------------------------------

  Widget _mailboxScreen(BuildContext context, MailboxView? view) {
    final c = context.colors;
    final mailbox = view?.mailbox;
    if (view == null || mailbox == null) return _listScreen(context, const [], const []);
    final connected = mailbox.connectedAt;
    final checked = mailbox.checkedAt;
    final found = switch (mailbox.lastFound) {
      0 => '',
      1 => ' · 1 new card',
      final n => ' · $n new cards',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          icon: Icons.mail_outline_rounded,
          colour: c.money,
          tint: c.moneyTint,
          title: view.address,
          subtitle: 'Connected on ${connected.day} ${_months[connected.month - 1]} ${connected.year}',
        ),
        const SizedBox(height: 18),
        SetupBordered(
          children: [
            _Fact(label: 'Used by', value: _usersLine(view.users)),
            _Fact(label: 'Last checked', value: checked == null ? 'Not yet' : '${_ago(checked)}$found'),
            const _Fact(label: 'Reads', value: 'New mail from your banks’ alert addresses, read-only'),
          ],
        ),
        const SizedBox(height: 18),
        _Note(
          icon: Icons.info_outline_rounded,
          text: 'Disconnect forgets the app password on this phone. Remove it in your Google Account too.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: LoopdButton(
                key: BankEmailSheet.newPasswordKey,
                tight: true,
                label: 'New app password',
                style: LoopdButtonStyle.outlined,
                onTap: () => _go(_Connect(view.address)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LoopdButton(
                key: BankEmailSheet.disconnectKey,
                label: 'Disconnect',
                accent: c.danger,
                onTap: () => _disconnect(view.address),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _usersLine(List<LedgerAccount> users) => users
      .map((account) => account.last4 == null ? account.nickname : '${account.nickname} ••${account.last4}')
      .join(' · ');

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
}

/// The tinted icon, title and line at the top of each screen.
class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.colour,
    required this.tint,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color colour;
  final Color tint;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(17)),
          child: Icon(icon, size: 26, color: colour),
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
                style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One alert email: connected, failing or not yet (E7, E10).
class _MailboxRow extends StatelessWidget {
  const _MailboxRow({
    required this.view,
    required this.status,
    required this.checking,
    required this.onOpen,
    required this.onConnect,
  });

  final MailboxView view;
  final ({String text, bool warn}) status;
  final bool checking;
  final VoidCallback? onOpen;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ok = view.connected && !view.needsPassword;
    final (icon, colour, tint) = switch ((view.connected, status.warn)) {
      (true, true) => (Icons.warning_amber_rounded, c.review, c.reviewTint),
      (true, false) => (Icons.check_rounded, c.money, c.moneyTint),
      _ => (Icons.mail_outline_rounded, c.textSecondary, c.surfaceRaised),
    };
    final line = checking ? 'Checking…' : status.text;
    final body = Row(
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
              Text(
                view.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.label.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                line,
                style: LoopdType.caption.copyWith(
                  color: status.warn ? c.review : c.textMuted,
                  fontWeight: status.warn ? FontWeight.w700 : FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return ConstrainedBox(
      key: BankEmailSheet.mailboxKey(view.address),
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10, top: 8, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: ok && onOpen != null
                  ? LoopdPressable(
                      onTap: onOpen,
                      label: '${view.address}, $line. Open',
                      pressedScale: 0.99,
                      child: body,
                    )
                  : Semantics(label: '${view.address}, $line', excludeSemantics: true, child: body),
            ),
            if (!ok) ...[
              const SizedBox(width: LoopdSpace.sm),
              LoopdPressable(
                key: BankEmailSheet.connectKey(view.address),
                onTap: onConnect,
                label: view.connected ? 'Reconnect ${view.address}' : 'Connect ${view.address}',
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: view.connected ? c.reviewTint : c.money,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    view.connected ? 'Reconnect' : 'Connect',
                    style: LoopdType.small.copyWith(
                      color: view.connected ? c.review : c.onAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "2 have no alert email": opens Accounts and cards.
class _MissingRow extends StatelessWidget {
  const _MissingRow({required this.missing});

  final List<LedgerAccount> missing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = switch (missing.length) {
      0 => 'Add an alert email',
      1 => '1 has no alert email',
      final n => '$n have no alert email',
    };
    final line = missing.isEmpty
        ? 'On a bank account or card, in Accounts and cards'
        : missing
              .map((account) => account.last4 == null ? account.nickname : '${account.nickname} ••${account.last4}')
              .join(' · ');
    return LoopdPressable(
      key: BankEmailSheet.missingKey,
      onTap: () => Navigator.of(context).pop(BankEmailResult.openAccounts),
      label: '$title. Open Accounts and cards',
      pressedScale: 0.99,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

/// A grey note with an icon.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: LoopdSpace.md),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: LoopdType.caption.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// One label and value in E11.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.lg, vertical: LoopdSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: LoopdType.caption.copyWith(color: c.textMuted)),
          const SizedBox(height: 3),
          Text(
            value,
            style: LoopdType.label.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
