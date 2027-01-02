import 'dart:async';
import 'dart:math';

import 'package:command_parser/command_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/platform/voice.dart';
import '../../../core/settings/voice_setting.dart';
import '../../../design_system/components/loopd_pressable.dart';
import '../../../design_system/components/loopd_voice_art.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_motion.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_theme.dart';
import '../../../design_system/loopd_typography.dart';
import '../../review/review.dart';
import '../domain/capture_answer.dart';
import '../domain/capture_reading.dart';
import 'capture_sheet.dart' show ReadingChip, toneColors;
import 'providers/capture_providers.dart';
import 'voice_entry.dart';

/// Opens the listening screen (canvas 42a to 42h; owner, 1 Jan 2027) out of
/// the mic's orb at [from], and listens at once.
///
/// What was heard is read by the capture line's own rules and shown as an
/// entry: [onSave] saves it, and gives false when it could not; [onEdit] opens
/// its form filled in. A question is answered in place. Anything that needs
/// the capture sheet, such as typing instead, goes to [onLine] with the words.
/// [onApp] opens an app on the phone, and gives false when there is none.
/// [onReview] accepts or deletes a card of the Review Inbox, by its id, there.
/// Nothing is saved without a tap on Save, except a waiting card that was told
/// to be accepted. `app/` passes them in (architecture rule 3).
Future<void> showVoiceScreen(
  BuildContext context, {
  required Voice voice,
  required Future<bool> Function(Command) onSave,
  required ValueChanged<Command> onEdit,
  required ValueChanged<String> onLine,
  required Future<bool> Function(OpenCommand) onApp,
  required void Function(String card, {required bool accept}) onReview,
  Rect? from,
}) {
  final reduced = LoopdMotion.of(context).reduced;
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      transitionDuration: reduced ? Duration.zero : const Duration(milliseconds: 1300),
      reverseTransitionDuration: reduced ? Duration.zero : const Duration(milliseconds: 600),
      pageBuilder: (_, animation, _) => VoiceScreen(
        voice: voice,
        onSave: onSave,
        onEdit: onEdit,
        onLine: onLine,
        onApp: onApp,
        onReview: onReview,
        from: from,
        opening: animation,
      ),
    ),
  );
}

/// Why it can't go on (canvas 42h).
enum _Problem {
  nothing(Icons.mic_none_rounded, 'Didn’t catch that', 'Say it again, or type it.', again: true),
  unclear(Icons.mic_none_rounded, 'Not sure what that is', 'Say it again, or change it by typing.', again: true),
  nowhere(Icons.mic_none_rounded, 'No page or app by that name', 'Say it again, or change it by typing.', again: true),
  offline(
    Icons.wifi_off_rounded,
    'No internet',
    'Google turns your voice into words online. Typing works without it.',
    again: false,
  ),
  blocked(
    Icons.mic_off_outlined,
    'The microphone is off',
    'Allow it for Loopd in Android’s settings, or type it.',
    again: true,
  ),
  noApp(
    Icons.mic_off_outlined,
    'No speech app',
    'This phone has no app that turns your voice into words. Typing works without it.',
    again: false,
  );

  const _Problem(this.icon, this.title, this.text, {required this.again});

  final IconData icon;
  final String title;
  final String text;

  /// Whether saying it again can help.
  final bool again;

  static _Problem of(String code) => switch (code) {
    'no_internet' => offline,
    'mic_blocked' => blocked,
    'no_speech_app' => noApp,
    _ => nothing,
  };
}

class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({
    required this.voice,
    required this.onSave,
    required this.onEdit,
    required this.onLine,
    required this.onApp,
    required this.onReview,
    required this.opening,
    this.from,
    super.key,
  });

  final Voice voice;
  final Future<bool> Function(Command) onSave;
  final ValueChanged<Command> onEdit;
  final ValueChanged<String> onLine;
  final Future<bool> Function(OpenCommand) onApp;
  final void Function(String card, {required bool accept}) onReview;
  final Animation<double> opening;
  final Rect? from;

  static const stopKey = ValueKey('voice-stop');

  /// The line of light, down the screen.
  static const line = 0.754;

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

const _black = Color(0xFF05060A);
const _white = Color(0xFFFFFFFF);
const _soft = Color(0xFFC3CADB);
const _faint = Color(0xFF98A0B5);
final _theme = loopdTheme(Brightness.dark);

class _VoiceScreenState extends ConsumerState<VoiceScreen> with SingleTickerProviderStateMixin {
  VoiceLanguage? _language;
  bool _listening = false;

  /// One more each time it starts listening, so that a late answer to the one
  /// before is not taken for this one.
  int _round = 0;

  /// What was heard: one line, or several with different amounts to choose
  /// from.
  List<String> _heard = const [];

  /// An entry with something missing, kept while that is said (owner, 1 Jan
  /// 2027), and the word that joins the two.
  ({String line, String joint, String needs})? _kept;
  _Problem? _problem;

  /// Cards of the Review Inbox to choose from, or none that fits (42f, 42h).
  ({ReviewCommand said, List<SpokenCard> cards})? _waiting;
  bool _saving = false;
  bool _couldNotSave = false;

  late final _light = ValueNotifier<VoiceLight>((time: 4, level: 0.07, open: 0, tint: LoopdVoiceArt.cool));
  late final Ticker _ticker = createTicker(_frame);
  Duration _last = Duration.zero;
  Color _tint = LoopdVoiceArt.cool;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.opening.addListener(_open);
    widget.voice.words.addListener(_newWords);
    // The mic is never left open behind another app.
    _lifecycle = AppLifecycleListener(onHide: () => widget.voice.cancel().ignore());
    unawaited(_start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moves = LoopdVoiceArt.animate && !LoopdMotion.of(context).reduced;
    if (moves && !_ticker.isActive) _ticker.start().ignore();
    if (!moves && _ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _lifecycle.dispose();
    widget.opening.removeListener(_open);
    widget.voice.words.removeListener(_newWords);
    if (_listening) widget.voice.cancel().ignore();
    _light.dispose();
    super.dispose();
  }

  void _open() {
    final (:time, :level, open: _, :tint) = _light.value;
    _light.value = (time: time, level: level, open: widget.opening.value, tint: tint);
  }

  /// The light follows the voice: up at once, down slowly.
  void _frame(Duration now) {
    final seconds = min((now - _last).inMicroseconds / 1e6, 0.05);
    _last = now;
    final (:time, :level, :open, :tint) = _light.value;
    final calm = 0.07 + 0.03 * sin(time * 2);
    final to = _listening ? max(calm, widget.voice.level.value) : calm;
    _light.value = (
      time: time + seconds,
      level: level + (to - level) * (1 - exp(-seconds * (to > level ? 18 : 5))),
      open: open,
      tint: Color.lerp(tint, _tint, 1 - exp(-seconds * 5))!,
    );
  }

  void _tintTo(Color tint) {
    _tint = tint;
    if (_ticker.isActive) return;
    final (:time, :level, :open, tint: _) = _light.value;
    _light.value = (time: time, level: level, open: open, tint: tint);
  }

  void _newWords() {
    final words = ref.read(commandWordsProvider).value;
    if (!_listening || words == null) return;
    final now = ref.read(captureClockProvider)();
    _tintToEntry(parseCommand(_withKept(widget.voice.words.value, words), words, now: now), words, now);
  }

  /// [said] added to the entry it completes, if any.
  String _withKept(String said, CommandWords words) => switch (_kept) {
    (:final line, :final joint, needs: _) => addToLine(line, said, joint, words, now: ref.read(captureClockProvider)()),
    null => said,
  };

  Future<void> _start() async {
    final language = _language ??= await VoiceSettingStore(ref.read(appDatabaseProvider)).load();
    if (mounted) await _listen(language);
  }

  Future<void> _listen(VoiceLanguage language) async {
    final round = ++_round;
    _tintTo(LoopdVoiceArt.cool);
    setState(() {
      _language = language;
      _listening = true;
      _heard = const [];
      _problem = null;
      _waiting = null;
      _couldNotSave = false;
    });
    var heard = const <String>[];
    _Problem? problem;
    try {
      heard = await widget.voice.listen(language.code);
      if (heard.isEmpty) problem = _Problem.nothing;
    } on PlatformException catch (error) {
      problem = _Problem.of(error.code);
    }
    // Closed while it listened.
    if (!mounted) return;
    final words = await ref.read(commandWordsProvider.future);
    if (!mounted || round != _round) return;
    final now = ref.read(captureClockProvider)();
    final kept = _kept;
    if (kept != null && problem == _Problem.nothing) problem = null;
    var lines = heardLines([for (final said in heard) _withKept(said, words)], words, now: now);
    // Nothing said, or nothing that helps: the entry stays as it was.
    if (kept != null && problem == null && (lines.isEmpty || parseCommand(lines.first, words, now: now) == null)) {
      lines = [kept.line];
    }
    final command = lines.length == 1 ? parseCommand(lines.single, words, now: now) : null;
    ({ReviewCommand said, List<SpokenCard> cards})? waiting;
    if (lines.length == 1 && command == null) problem = _Problem.unclear;
    // Cards and text tools live on the capture sheet.
    if (command is ChoiceCommand || command is ToolCommand) return _close(() => widget.onLine(lines.single));
    if (command is ReviewCommand && command.all) return _close(() => widget.onEdit(command));
    if (command is ReviewCommand) {
      final said = [for (final line in heard) parseCommand(line, words, now: now)].whereType<ReviewCommand>().toList();
      final (:cards, :sure) = await findSpokenCards(
        ProviderScope.containerOf(context, listen: false),
        said.isEmpty ? [command] : said,
        now: now,
      );
      if (!mounted || round != _round) return;
      if (sure) return _close(() => widget.onReview(cards.single.id, accept: command.accept));
      waiting = (said: command, cards: cards);
    }
    if (command is OpenCommand) {
      // A page that was only guessed: an app of that name comes first.
      final app = (command.page == null || !command.sure) && await widget.onApp(command);
      if (!mounted || round != _round) return;
      if (app) return _close();
      if (command.page case final page?) return _close(() => widget.onEdit(OpenCommand(page.label, page)));
      problem = _Problem.nowhere;
    }
    setState(() {
      _listening = false;
      _heard = lines;
      _problem = problem;
      _waiting = waiting;
      if (problem == null) _kept = null;
    });
    _tintToEntry(command, words, now);
  }

  void _tintToEntry(Command? command, CommandWords words, DateTime now) {
    if (command == null) return;
    if (VoiceEntry.of(command, words, now: now) case final entry?) {
      _tintTo(toneColors(entry.tone, LoopdColors.dark).$1);
    }
  }

  Future<void> _switchTo(VoiceLanguage language) async {
    if (language == _language) return;
    await VoiceSettingStore(ref.read(appDatabaseProvider)).save(language);
    if (!mounted) return;
    // Said so far in the other language is no use in this one.
    await _listen(language);
  }

  void _close([VoidCallback? then]) {
    Navigator.of(context).pop();
    then?.call();
  }

  Future<void> _save(Command command) async {
    setState(() {
      _saving = true;
      _couldNotSave = false;
    });
    final saved = await widget.onSave(command);
    if (!mounted) return;
    if (saved) return _close();
    setState(() {
      _saving = false;
      _couldNotSave = true;
    });
  }

  void _again() {
    _kept = null;
    _retry();
  }

  void _retry() => unawaited(_listen(_language!));

  /// Only what is missing is said; the rest stays.
  void _sayRest(VoiceEntry entry) {
    _kept = (line: _heard.single, joint: entry.joint!, needs: entry.needs!);
    _retry();
  }

  void _type() => _close(() => widget.onLine(_heard.firstOrNull ?? _kept?.line ?? ''));

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          return AnimatedBuilder(
            animation: widget.opening,
            // A circle opens from the mic.
            builder: (context, page) => widget.opening.isCompleted
                ? page!
                : ClipPath(
                    clipper: _Circle(
                      from: widget.from?.center ?? Offset(size.width / 2, size.height),
                      open: Curves.easeInOutCubic.transform(min(widget.opening.value * 1.5, 1)),
                    ),
                    child: page,
                  ),
            child: Material(
              color: _black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: VoiceLightPainter(light: _light, from: widget.from, line: VoiceScreen.line),
                  ),
                  FadeTransition(
                    opacity: CurvedAnimation(parent: widget.opening, curve: const Interval(0.6, 1)),
                    child: _page(context, size),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _page(BuildContext context, Size size) {
    final words = ref.watch(commandWordsProvider).value;
    final pad = MediaQuery.viewPaddingOf(context);
    final now = ref.watch(captureClockProvider)();
    final command = words == null || _heard.length != 1 ? null : parseCommand(_heard.single, words, now: now);
    final entry = command == null ? null : VoiceEntry.of(command, words!, now: now);
    final answer = command is Question ? ref.watch(captureAnswerProvider(command)).value : null;
    final bottom = max<double>(44, pad.bottom + LoopdSpace.xl);
    // What is said, above the line of light.
    final above = size.height * (1 - VoiceScreen.line) + 14;
    final (body, tools) = switch (_problem) {
      _ when _listening => (_words(above), _stop()),
      final problem? => (_why(problem), null),
      _ when _waiting != null => (_cards(_waiting!), _cardButtons()),
      _ when _heard.length > 1 => (_amounts(words!, now), _button('Neither, say it again', _again, mic: true)),
      _ when entry != null => (_entry(entry), _entryButtons(entry)),
      _ when answer != null => (_answer(answer), _button('Ask something else', _again, mic: true)),
      _ => (const SizedBox.shrink(), null),
    };
    final showsLine = _listening || entry != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: LoopdSpace.xxl,
          right: LoopdSpace.xxl,
          top: pad.top + 64,
          bottom: showsLine ? above : bottom + 76,
          child: AnimatedSwitcher(
            duration: LoopdMotion.of(context).sheet,
            child: KeyedSubtree(key: ValueKey((_round, _listening)), child: body),
          ),
        ),
        Positioned(left: 20, right: LoopdSpace.md, top: pad.top + LoopdSpace.md, child: _top()),
        if (tools != null) Positioned(left: LoopdSpace.xxl, right: LoopdSpace.xxl, bottom: bottom, child: tools),
      ],
    );
  }

  Widget _top() => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              for (final language in VoiceLanguage.values)
                LoopdPressable(
                  onTap: () => _switchTo(language),
                  label: 'Speak in ${language.label}',
                  selected: language == _language,
                  child: Container(
                    height: LoopdSize.minTouch,
                    margin: const EdgeInsets.only(right: 18),
                    alignment: Alignment.center,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: language == _language ? _white : Colors.transparent, width: 2),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          language.label,
                          style: LoopdType.bodyStrong.copyWith(color: language == _language ? _white : _faint),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      LoopdPressable(
        onTap: _close,
        label: 'Close',
        child: const SizedBox.square(
          dimension: LoopdSize.button,
          child: Icon(Icons.close_rounded, size: 24, color: _white),
        ),
      ),
    ],
  );

  /// What it makes of the words so far: the capture line's own chips.
  List<CaptureChip> _soFar(String text) {
    final words = ref.read(commandWordsProvider).value;
    final now = ref.read(captureClockProvider)();
    final command = words == null
        ? null
        : parseCommand(text.isEmpty ? _kept!.line : _withKept(text, words), words, now: now);
    return command == null ? const [] : CaptureReading.of(command, words!, now: now).chips;
  }

  /// The words as they come, each rising in, smaller when there are many, and
  /// under them what they are understood as.
  Widget _words(double above) => ValueListenableBuilder(
    valueListenable: widget.voice.words,
    builder: (context, text, _) {
      if (text.isEmpty && _kept != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: LoopdSpace.xl,
            children: [
              Text(
                _kept!.needs,
                textAlign: TextAlign.center,
                style: LoopdType.title.copyWith(color: _white, fontSize: 27),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [for (final chip in _soFar(text)) ReadingChip(chip)],
              ),
            ],
          ),
        );
      }
      if (text.isEmpty) {
        return Center(
          child: Text(
            _language == VoiceLanguage.english
                ? 'Say something like\n“spent 250 on lunch”'
                : 'Say something like\n“நேத்து பெட்ரோலுக்கு 500 ரூபாய்”',
            textAlign: TextAlign.center,
            style: LoopdType.body.copyWith(color: _faint, height: 1.6),
          ),
        );
      }
      final size = switch (text.length) {
        <= 30 => 44.0,
        <= 60 => 34.0,
        _ => 27.0,
      };
      final quick = LoopdMotion.of(context).reduced;
      Widget rise(Object key, Widget child) => TweenAnimationBuilder(
        key: ValueKey(key),
        tween: Tween<double>(begin: quick ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        builder: (context, shown, child) => Opacity(
          opacity: shown,
          child: Transform.translate(offset: Offset(0, 8 * (1 - shown)), child: child),
        ),
        child: child,
      );
      return Semantics(
        liveRegion: true,
        label: text,
        excludeSemantics: true,
        child: Center(
          child: SingleChildScrollView(
            // The newest words stay in view.
            reverse: true,
            child: Column(
              spacing: LoopdSpace.xl,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: size / 4,
                  children: [
                    for (final (i, word) in text.split(' ').indexed)
                      rise(
                        i,
                        Text(
                          word,
                          style: LoopdType.title.copyWith(
                            color: _white,
                            fontSize: size,
                            height: 1.42,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final chip in _soFar(text)) rise(chip.label, ReadingChip(chip))],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _stop() => Column(
    children: [
      Text('Listening', style: LoopdType.body.copyWith(color: _soft)),
      const SizedBox(height: LoopdSpace.lg),
      LoopdPressable(
        key: VoiceScreen.stopKey,
        onTap: () => widget.voice.stop().ignore(),
        label: 'Stop',
        pressedScale: 0.9,
        child: Container(
          width: 68,
          height: 68,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: _white, shape: BoxShape.circle),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: _black, borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ),
    ],
  );

  /// What it was understood as: the amount, who or what, and the rest.
  Widget _entry(VoiceEntry entry) {
    final accent = toneColors(entry.tone, LoopdColors.dark).$1;
    final words = entry.command is TaskCommand || entry.command is NoteCommand;
    final note = _couldNotSave ? 'That could not be saved. Edit it, or try again.' : entry.needs;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            if (words)
              Text(
                entry.big,
                textAlign: TextAlign.center,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: LoopdType.title.copyWith(
                  color: _white,
                  fontSize: entry.big.length <= 30 ? 38 : 27,
                  height: 1.3,
                  letterSpacing: -0.6,
                ),
              )
            else
              FittedBox(
                child: Text(
                  entry.big,
                  style: LoopdType.amountLarge.copyWith(color: _white, fontSize: 64, letterSpacing: -2, height: 1.12),
                ),
              ),
            const SizedBox(height: LoopdSpace.xs),
            Text(
              entry.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LoopdType.title.copyWith(color: accent, fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 22),
            for (final fact in entry.facts)
              Padding(
                padding: const EdgeInsets.only(bottom: LoopdSpace.xs),
                child: Text(
                  fact,
                  textAlign: TextAlign.center,
                  style: LoopdType.body.copyWith(color: _soft, fontSize: 16),
                ),
              ),
            if (note != null) ...[
              const SizedBox(height: LoopdSpace.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  textAlign: TextAlign.center,
                  style: LoopdType.bodyStrong.copyWith(color: LoopdColors.dark.review),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _entryButtons(VoiceEntry entry) {
    void edit() => _close(() => widget.onEdit(entry.command));
    // Nothing to change in the form when the friend owes nothing.
    final editable = entry.command is! RepaymentCommand || (entry.command as RepaymentCommand).personId != null;
    if (entry.joint != null) {
      return Row(
        spacing: LoopdSpace.md,
        children: [
          Expanded(flex: 10, child: _wide('Edit', edit, look: _Look.line)),
          Expanded(
            flex: 15,
            child: _wide('Say the rest', () => _sayRest(entry), look: _Look.white, icon: Icons.mic_none_rounded),
          ),
        ],
      );
    }
    return Row(
      spacing: LoopdSpace.md,
      children: [
        _round2(Icons.mic_none_rounded, 'Say it again', _saving ? null : _again),
        if (editable)
          Expanded(
            flex: 10,
            child: _wide('Edit', _saving ? null : edit, look: entry.needs == null ? _Look.line : _Look.white),
          ),
        if (!editable) Expanded(flex: 10, child: _wide('Type it', _type, look: _Look.white)),
        if (entry.needs == null)
          Expanded(flex: 15, child: _wide('Save', _saving ? null : () => _save(entry.command), look: _Look.save)),
      ],
    );
  }

  /// Which amount? (canvas 42d)
  Widget _amounts(CommandWords words, DateTime now) =>
      _question('Which amount?', 'It was heard ${_heard.length == 2 ? 'two' : 'three'} ways.', [
        for (final line in _heard)
          if (parseCommand(line, words, now: now) case final command?)
            if (VoiceEntry.of(command, words, now: now) case final entry?)
              LoopdPressable(
                onTap: () {
                  setState(() => _heard = [line]);
                  _tintToEntry(command, words, now);
                },
                label: '${entry.big}, $line',
                child: Container(
                  constraints: const BoxConstraints(minHeight: 104),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: LoopdSpace.lg),
                  decoration: _glass,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              child: Text(
                                entry.big,
                                style: LoopdType.amountLarge.copyWith(color: _white, fontSize: 38, height: 1.15),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '“$line”',
                              style: LoopdType.label.copyWith(color: _soft, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(Icons.chevron_right_rounded, size: 24, color: _soft),
                    ],
                  ),
                ),
              ),
      ]);

  /// Accept which one? (canvas 42f), or that there is none (42h).
  Widget _cards(({ReviewCommand said, List<SpokenCard> cards}) waiting) {
    final (:said, :cards) = waiting;
    final what = said.accept ? 'Accept' : 'Delete';
    final heard = '“${_heard.first}”';
    if (cards.isEmpty) {
      return _question('Nothing to ${what.toLowerCase()}', heard, [
        Text(switch (said) {
          _ when said.amountPaise == null && said.named.isEmpty => 'Nothing is waiting in the Review Inbox.',
          _ when said.named.contains('bill') => 'No card bill is waiting in the Review Inbox.',
          _ => 'Nothing like that is waiting in the Review Inbox.',
        }, style: LoopdType.bodyStrong.copyWith(color: _white, height: 1.5)),
      ]);
    }
    return _question(cards.length == 1 ? '$what this one?' : '$what which one?', heard, [
      for (final card in cards)
        LoopdPressable(
          onTap: () => _close(() => widget.onReview(card.id, accept: said.accept)),
          label: [what, card.title, ?card.amount, card.fact].join(', '),
          child: Container(
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: LoopdSpace.lg),
            decoration: _glass,
            child: Row(
              spacing: 14,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      Text(
                        card.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LoopdType.heading.copyWith(color: _white),
                      ),
                      Text(
                        card.fact,
                        style: LoopdType.label.copyWith(color: _soft, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                if (card.amount case final amount?)
                  Text(amount, style: LoopdType.amountLarge.copyWith(color: _white, fontSize: 24)),
              ],
            ),
          ),
        ),
    ]);
  }

  Widget _cardButtons() => Row(
    spacing: LoopdSpace.md,
    children: [
      _round2(Icons.mic_none_rounded, 'Say it again', _again),
      Expanded(
        child: _wide(
          'Open the Review Inbox',
          () => _close(() => widget.onEdit(OpenCommand(LoopdPage.review.label, LoopdPage.review))),
          look: _Look.white,
        ),
      ),
    ],
  );

  Widget _answer(CaptureAnswer answer) => _question(answer.big, answer.small, [
    if (answer.rows.isNotEmpty)
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: _glass,
        child: Column(
          children: [
            for (final row in answer.rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: LoopdSpace.md),
                      decoration: BoxDecoration(
                        color: toneColors(row.tone, LoopdColors.dark).$1,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.left, style: LoopdType.bodyStrong.copyWith(color: _white)),
                          Text(
                            row.sub,
                            style: LoopdType.small.copyWith(color: _soft, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LoopdSpace.md),
                    Text(row.right, style: LoopdType.bodyStrong.copyWith(color: _white)),
                  ],
                ),
              ),
          ],
        ),
      ),
  ]);

  Widget _question(String title, String text, List<Widget> below) => ListView(
    padding: const EdgeInsets.only(top: 10),
    children: [
      Text(title, style: LoopdType.title.copyWith(color: _white, fontSize: 34, height: 1.15, letterSpacing: -0.8)),
      const SizedBox(height: LoopdSpace.sm),
      Text(text, style: LoopdType.body.copyWith(color: _soft, fontSize: 16, height: 1.5)),
      const SizedBox(height: LoopdSpace.xl),
      for (final one in below)
        Padding(
          padding: const EdgeInsets.only(bottom: LoopdSpace.md),
          child: one,
        ),
    ],
  );

  Widget _why(_Problem problem) => Center(
    child: SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: _glass,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: LoopdSpace.md,
              children: [
                Icon(problem.icon, size: 24, color: _white),
                Expanded(
                  child: Text(problem.title, style: LoopdType.title.copyWith(color: _white, fontSize: 20)),
                ),
              ],
            ),
            const SizedBox(height: LoopdSpace.sm),
            if (_heard.firstOrNull case final heard?)
              Padding(
                padding: const EdgeInsets.only(bottom: LoopdSpace.xs),
                child: Text('“$heard”', style: LoopdType.bodyStrong.copyWith(color: _white, height: 1.5)),
              ),
            Text(
              problem.text,
              style: LoopdType.body.copyWith(color: _soft, fontWeight: FontWeight.w500, height: 1.5),
            ),
            const SizedBox(height: LoopdSpace.lg),
            Row(
              spacing: 10,
              children: [
                Expanded(child: _wide('Type it', _type, look: problem.again ? _Look.line : _Look.white)),
                if (problem.again) Expanded(child: _wide('Say it again', _retry, look: _Look.white)),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  static final _glass = BoxDecoration(
    color: _white.withValues(alpha: 0.085),
    border: Border.all(color: _white.withValues(alpha: 0.13)),
    borderRadius: BorderRadius.circular(28),
  );

  Widget _button(String label, VoidCallback onTap, {bool mic = false}) =>
      _wide(label, onTap, look: _Look.white, icon: mic ? Icons.mic_none_rounded : null);

  Widget _round2(IconData icon, String label, VoidCallback? onTap) => LoopdPressable(
    onTap: onTap,
    label: label,
    child: Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(color: _white.withValues(alpha: 0.12), shape: BoxShape.circle),
      child: Icon(icon, size: 24, color: _white),
    ),
  );

  Widget _wide(String label, VoidCallback? onTap, {required _Look look, IconData? icon}) {
    final ink = look == _Look.line ? _white : _black;
    return LoopdPressable(
      onTap: onTap,
      label: label,
      child: Container(
        height: 60,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.md),
        decoration: BoxDecoration(
          color: switch (look) {
            _Look.line => null,
            _Look.white => _white,
            _Look.save => LoopdColors.dark.money,
          },
          border: look == _Look.line ? Border.all(color: _white.withValues(alpha: 0.34), width: 1.5) : null,
          borderRadius: BorderRadius.circular(LoopdRadius.pill),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 9,
            children: [
              if (icon ?? (look == _Look.save ? Icons.check_rounded : null) case final icon?)
                Icon(icon, size: 22, color: ink),
              Text(label, style: LoopdType.heading.copyWith(color: ink)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Green is only ever Save.
enum _Look { line, white, save }

class _Circle extends CustomClipper<Path> {
  const _Circle({required this.from, required this.open});

  final Offset from;
  final double open;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: from, radius: (size.longestSide + from.distance) * open));

  @override
  bool shouldReclip(_Circle old) => old.from != from || old.open != open;
}
