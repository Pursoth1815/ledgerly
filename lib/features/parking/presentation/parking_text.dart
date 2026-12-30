import '../../../core/planner/planner_types.dart' show shortDate, taskDay;

/// "6:40 pm".
String _clock(DateTime at) {
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '$hour:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'am' : 'pm'}';
}

/// Null for a day before yesterday.
String? _nearDay(DateTime at, DateTime now) {
  if (taskDay(at) == taskDay(now)) return 'today';
  if (taskDay(at) == DateTime(now.year, now.month, now.day - 1)) return 'yesterday';
  return null;
}

/// "Today, 6:40 pm", "Yesterday, 6:40 pm" or "28 Dec, 6:40 pm".
String savedAtText(DateTime at, DateTime now) {
  final day = switch (_nearDay(at, now)) {
    'today' => 'Today',
    'yesterday' => 'Yesterday',
    _ => shortDate(at),
  };
  return '$day, ${_clock(at)}';
}

/// "Parked at 6:40 pm", with the day when it was not today.
String parkedAtText(DateTime at, DateTime now) => switch (_nearDay(at, now)) {
  'today' => 'Parked at ${_clock(at)}',
  'yesterday' => 'Parked yesterday at ${_clock(at)}',
  _ => 'Parked on ${shortDate(at)} at ${_clock(at)}',
};

/// "Just now", "50 min", "1 h 50 min" or "2 days".
String parkedForText(DateTime at, DateTime now) {
  final time = now.difference(at);
  if (time.inMinutes < 1) return 'Just now';
  final minutes = time.inMinutes % 60;
  return switch (time.inHours) {
    0 => '$minutes min',
    < 24 => minutes == 0 ? '${time.inHours} h' : '${time.inHours} h $minutes min',
    _ => time.inDays == 1 ? '1 day' : '${time.inDays} days',
  };
}
