import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/logging/log_store.dart';
import '../../../core/platform/shared_text.dart';
import '../../../design_system/components/loopd_button.dart';
import '../../../design_system/components/loopd_check.dart';
import '../../../design_system/components/loopd_segmented.dart';
import '../../../design_system/components/loopd_setup_parts.dart';
import '../../../design_system/components/loopd_sheet.dart';
import '../../../design_system/components/loopd_toast.dart';
import '../../../design_system/loopd_colors.dart';
import '../../../design_system/loopd_spacing.dart';
import '../../../design_system/loopd_typography.dart';

final _log = Logger('features.logs');

/// Opens Export logs (mockup 10h), from More.
Future<void> showExportLogsSheet(BuildContext context, {DateTime Function() clock = DateTime.now}) =>
    showLoopdSheet<void>(
      context: context,
      builder: (_) => ExportLogsSheet(clock: clock),
    );

/// Which days and which parts of the log on this phone go in the file, the
/// last lines as they will be, and Share: a plain text file, handed to the
/// app the owner picks.
class ExportLogsSheet extends ConsumerStatefulWidget {
  const ExportLogsSheet({this.clock = DateTime.now, super.key});

  final DateTime Function() clock;

  static const shareKey = ValueKey('logs-share');

  @override
  ConsumerState<ExportLogsSheet> createState() => _ExportLogsSheetState();
}

class _ExportLogsSheetState extends ConsumerState<ExportLogsSheet> {
  static const _previewLines = 4;

  late final List<LogLine> _lines = _read();
  int _days = 7;
  final _parts = LogPart.values.toSet();

  LogStore get _store => ref.read(logStoreProvider);

  List<LogLine> _read() {
    try {
      return _store.read();
    } on Exception catch (error) {
      _log.warning('read_failed type=${error.runtimeType}');
      return const [];
    }
  }

  Future<void> _share(String text) async {
    final today = widget.clock().toString().substring(0, 10);
    try {
      await ref.read(shareApiProvider).shareTextFile('loopd-logs-$today.txt', text);
    } on Exception catch (error) {
      _log.warning('share_failed type=${error.runtimeType}');
      if (mounted) {
        showLoopdToast(context, 'The logs couldn’t be shared. Try again.', kind: LoopdToastKind.problem);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inTime = [
      for (final line in _lines)
        if (_store.isWithin(line.day, _days)) line,
    ];
    final chosen = inTime.where((line) => _parts.contains(line.part)).toList();
    final text = _file(chosen);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text('Export logs', style: LoopdType.title.copyWith(color: c.textPrimary)),
        ),
        const SizedBox(height: LoopdSpace.xs),
        Text(
          'A file to help find a problem.',
          style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: LoopdSpace.lg),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PrivacyNote(),
                const SizedBox(height: LoopdSpace.xl),
                _Heading('Time range'),
                const SizedBox(height: LoopdSpace.sm),
                LoopdSegmented<int>(
                  segments: [
                    for (final (days, label) in const [(1, 'Today'), (7, '7 days'), (LogStore.keepDays, '30 days')])
                      LoopdSegment(value: days, label: label, color: c.money),
                  ],
                  selected: _days,
                  onChanged: (days) => setState(() => _days = days),
                ),
                const SizedBox(height: LoopdSpace.lg),
                SetupBordered(
                  children: [
                    for (final part in LogPart.values)
                      _PartRow(
                        label: _name(part),
                        lines: inTime.where((line) => line.part == part).length,
                        on: _parts.contains(part),
                        onChanged: (on) => setState(() => on ? _parts.add(part) : _parts.remove(part)),
                      ),
                  ],
                ),
                const SizedBox(height: LoopdSpace.xl),
                _Heading('Preview'),
                const SizedBox(height: LoopdSpace.sm),
                _Preview(
                  lines: chosen.skip(chosen.length > _previewLines ? chosen.length - _previewLines : 0).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: LoopdSpace.lg),
        LoopdButton(
          key: ExportLogsSheet.shareKey,
          icon: Icons.share_outlined,
          label: chosen.isEmpty ? 'Share logs' : 'Share logs · ${(utf8.encode(text).length / 1024).ceil()} KB',
          onTap: chosen.isEmpty ? null : () => _share(text),
        ),
        const SizedBox(height: LoopdSpace.sm),
        Text(
          'Plain text file · you choose the app',
          textAlign: TextAlign.center,
          style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// What went wrong comes first, on its own; then everything else.
  String _file(List<LogLine> chosen) {
    String written(Iterable<LogLine> lines) =>
        [for (final line in lines) '${line.day} ${line.time} ${line.part.tag.padRight(6)} ${line.text}\n'].join();
    final errors = chosen.where((line) => line.part == LogPart.error);
    return [
      if (_parts.contains(LogPart.error)) 'ERRORS: ${errors.isEmpty ? 'none' : errors.length}\n${written(errors)}\n',
      written(chosen.where((line) => line.part != LogPart.error)),
    ].join();
  }

  static String _name(LogPart part) => switch (part) {
    LogPart.error => 'Errors',
    LogPart.sms => 'SMS and bank emails',
    LogPart.reminders => 'Reminders',
    LogPart.backup => 'Backup',
    LogPart.app => 'App',
  };
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: LoopdType.small.copyWith(color: context.colors.textMuted)),
  );
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(LoopdSpace.lg),
      decoration: BoxDecoration(color: c.moneyTint, borderRadius: BorderRadius.circular(LoopdRadius.cardLarge)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, size: 22, color: c.money),
          const SizedBox(width: LoopdSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Private by design',
                  style: LoopdType.body.copyWith(color: c.textPrimary, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: LoopdSpace.xs),
                Text(
                  'Amounts, names, account digits and message text are never in it. Use this only when something isn’t '
                  'working.',
                  style: LoopdType.small.copyWith(color: c.textSecondary, fontWeight: FontWeight.w500, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One part of the log and how many lines it has in the time chosen. The
/// whole row ticks it.
class _PartRow extends StatelessWidget {
  const _PartRow({required this.label, required this.lines, required this.on, required this.onChanged});

  final String label;
  final int lines;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = lines == 1 ? '1 line' : '$lines lines';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => onChanged(!on),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LoopdSpace.sm),
          child: Row(
            children: [
              LoopdCheck(done: on, onChanged: onChanged, label: '$label, $count'),
              const SizedBox(width: LoopdSpace.xs),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(label, style: LoopdType.body.copyWith(color: c.textPrimary)),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  count,
                  style: LoopdType.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: LoopdSpace.sm),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last lines of the file, one row each: the time, the part and what
/// happened.
class _Preview extends StatelessWidget {
  const _Preview({required this.lines});

  final List<LogLine> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = LoopdType.code.copyWith(color: c.textSecondary, fontSize: 11, height: 1.7);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: lines.isEmpty
          ? Text('Nothing was logged in this time.', style: style)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in lines)
                  Text(
                    '${line.time.substring(0, 5)} ${line.part.tag.padRight(6)} ${line.text}',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
              ],
            ),
    );
  }
}
