/// 1234 -> 1.2k, 2500000 -> 2.5M.
String compactNumber(int n) {
  final a = n.abs();
  String scaled(double v, String unit) {
    final s = v >= 100 ? v.truncate().toString() : _oneDecimal(v);
    return '${n < 0 ? '-' : ''}$s$unit';
  }

  if (a < 1000) return '$n';
  if (a < 1000000) return scaled(a / 1000, 'k');
  return scaled(a / 1000000, 'M');
}

// Truncated, so 999,999 reads 999k rather than 1000k.
String _oneDecimal(double v) {
  final s = ((v * 10).truncate() / 10).toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

String plural(int n, String noun) =>
    '${compactNumber(n)} ${n == 1 ? noun : '${noun}s'}';

/// Short relative time: "now", "5m", "3h", "2d", then a date.
String timeAgo(DateTime? time, {DateTime? now}) {
  if (time == null) return '';
  final current = now ?? DateTime.now();
  final d = current.difference(time);
  if (d.inMinutes < 1) return 'now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  if (d.inDays < 30) return '${d.inDays}d';
  final local = time.toLocal();
  final date = '${local.day} ${_months[local.month - 1].substring(0, 3)}';
  return local.year == current.year ? date : '$date ${local.year}';
}

/// "Tuesday, 29 December 2026", for the masthead.
String longDate(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// Flattens Markdown to one line of plain text for feed excerpts.
String excerpt(String markdown, {int max = 280}) {
  final text = markdown
      .replaceAll(RegExp(r'^:::.*$', multiLine: true), ' ')
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), ' ')
      .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
      .replaceAll(
        RegExp(r'^\s{0,3}(#{1,6}|>|[-*+]|\d+\.)\s+', multiLine: true),
        '',
      )
      .replaceAll(RegExp(r'[*`~]|__'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text.length <= max) return text;
  final cut = text.lastIndexOf(' ', max);
  return '${text.substring(0, cut > max ~/ 2 ? cut : max)}…';
}

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
