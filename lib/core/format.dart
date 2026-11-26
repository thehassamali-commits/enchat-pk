/// Small helpers that turn times into short text. No outside library needed.
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// 21:05
String formatClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

/// 25 Nov, 21:05
String formatWhen(DateTime time) =>
    '${time.day} ${_months[time.month - 1]}, ${formatClock(time)}';
