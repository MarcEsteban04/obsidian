/// Compact, human dates: "Just now", "5m ago", "Yesterday", "Oct 2".
abstract final class RelativeDate {
  static const _months = [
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

  static String format(DateTime date, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = current.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';

    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(date.year, date.month, date.day);
    final days = today.difference(day).inDays;

    if (days == 0) return '${diff.inHours}h ago';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '${days}d ago';
    return full(date, now: current);
  }

  /// [format] for use mid-sentence: "changed just now", "changed Oct 2".
  static String inline(DateTime date, {DateTime? now}) {
    final label = format(date, now: now);
    return label == 'Just now' || label == 'Yesterday'
        ? label.toLowerCase()
        : label;
  }

  static const _monthNames = [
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

  /// "October 2026".
  static String monthYear(DateTime date) =>
      '${_monthNames[date.month - 1]} ${date.year}';

  /// "Oct 2", or "Oct 2, 2025" outside the current year.
  static String full(DateTime date, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final label = '${_months[date.month - 1]} ${date.day}';
    return date.year == current.year ? label : '$label, ${date.year}';
  }
}
