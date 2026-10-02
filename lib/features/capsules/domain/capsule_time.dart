/// Words for how long until (or since) something, for capsule countdowns.
abstract final class CapsuleTime {
  /// "in 1 year 2 months", "in 23 days", "in 5 h 12 min", "in under a
  /// minute". Without the "in" when [prefix] is false.
  static String until(Duration left, {bool prefix = true}) {
    final words = _span(left);
    return prefix ? 'in $words' : words;
  }

  /// "1 year", "3 months", "12 days": how long something waited.
  static String span(Duration d) => _span(d);

  static String _span(Duration d) {
    if (d.inSeconds < 60) return 'under a minute';
    final days = d.inDays;
    // Rounded, so a capsule opening at midnight a year away (364 days and
    // some hours) still reads "1 year".
    if (days >= 350) {
      final years = (days / 365).round();
      final months = ((days - years * 365) / 30.4).round();
      return [_n(years, 'year'), if (months > 0) _n(months, 'month')].join(' ');
    }
    if (days >= 60) return _n((days / 30.4).round(), 'month');
    if (days >= 1) return _n(days, 'day');
    final hours = d.inHours;
    final minutes = d.inMinutes % 60;
    if (hours >= 1) return minutes == 0 ? '$hours h' : '$hours h $minutes min';
    return '${d.inMinutes} min';
  }

  static String _n(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';
}
