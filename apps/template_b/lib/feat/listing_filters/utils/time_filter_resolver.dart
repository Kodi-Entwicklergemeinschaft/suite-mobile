/// Concrete date range resolved from a `time` filter group selection.
class TimeFilterRange {
  final DateTime from;
  final DateTime to;

  const TimeFilterRange(this.from, this.to);
}

/// Maps a `time_filter` selection to a concrete [TimeFilterRange] so the
/// listings API receives `eventStartFrom`/`eventStartTo` instead of the raw
/// backend option key.
///
/// `customDate` backs the `custom_date` option: the user picks a single day
/// (no range), and it resolves to that day's start through the start of the
/// *next* day — i.e. midnight rolling into the following date — rather than
/// 23:59:59 of the same day like the other presets.
TimeFilterRange? resolveTimeFilterRange({
  String? timeFilterKey,
  DateTime? customDate,
}) {
  switch (timeFilterKey) {
    case 'today':
      final date = DateTime.now();
      return TimeFilterRange(_startOfDay(date), _endOfDay(date));
    case 'tomorrow':
      final date = DateTime.now().add(const Duration(days: 1));
      return TimeFilterRange(_startOfDay(date), _endOfDay(date));
    case 'this_week':
      final today = DateTime.now();
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      return TimeFilterRange(_startOfDay(monday), _endOfDay(sunday));
    case 'next_week':
      final today = DateTime.now();
      final nextMonday = today.add(Duration(days: 8 - today.weekday));
      final nextSunday = nextMonday.add(const Duration(days: 6));
      return TimeFilterRange(_startOfDay(nextMonday), _endOfDay(nextSunday));
    case 'this_month':
      final today = DateTime.now();
      final firstDay = DateTime(today.year, today.month, 1);
      final lastDay = DateTime(
        today.year,
        today.month + 1,
        1,
      ).subtract(const Duration(days: 1));
      return TimeFilterRange(_startOfDay(firstDay), _endOfDay(lastDay));
    case 'custom_date':
      if (customDate == null) return null;
      final nextDay = customDate.add(const Duration(days: 1));
      return TimeFilterRange(_startOfDay(customDate), _startOfDay(nextDay));
    default:
      return null;
  }
}

DateTime _startOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime _endOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59);
