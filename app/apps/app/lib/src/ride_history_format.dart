const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// Formats a ride timestamp for the logbook, e.g. `Today · 18:42`.
String formatRideWhen(DateTime when, {DateTime? now}) {
  final local = when.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final time = '${_two(local.hour)}:${_two(local.minute)}';
  final today = DateTime(reference.year, reference.month, reference.day);
  final day = DateTime(local.year, local.month, local.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today · $time';
  if (diff == 1) return 'Yesterday · $time';
  final date = '${local.day} ${_months[local.month - 1]}';
  if (local.year == reference.year) return '$date · $time';
  return '$date ${local.year} · $time';
}

/// Time-of-day greeting for the Home hero.
String greetingForHour(int hour) {
  if (hour < 5) return 'Still up';
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  if (hour < 21) return 'Good evening';
  return 'Night ride';
}
