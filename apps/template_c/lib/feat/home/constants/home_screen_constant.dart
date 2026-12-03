enum HomeScreenConstant {
  contentSliderV1('content_slider_v1'),
  contentSliderV2('content_slider_v2'),
  contentSliderV3('content_slider_v3');

  final String value;
  const HomeScreenConstant(this.value);

  static HomeScreenConstant? fromValue(String? value) {
    if (value == null) return null;
    return HomeScreenConstant.values.where((e) => e.value == value).firstOrNull;
  }
}

const List<String> _weekdayFilterKeys = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// A single rolling day-tab beyond Today/Tomorrow — one of the 5 additional
/// "Seven Days" chips. A plain class rather than a fixed Mon–Sun enum since
/// the day set rolls forward daily and never shows an already-passed day.
class HomeWeekDay {
  /// Stable filter key derived from the actual weekday name — independent
  /// of display labels/translations. e.g. `"monday"`, `"friday"`.
  final String filterKey;

  /// The concrete calendar date this chip represents.
  final DateTime date;

  const HomeWeekDay({required this.filterKey, required this.date});

  /// The 5 rolling days beyond Today/Tomorrow: `today+2 … today+6`.
  /// Computed fresh from [DateTime.now()] so the set — and each day's
  /// [filterKey] — rolls forward automatically and never includes an
  /// already-passed day.
  static List<HomeWeekDay> rollingDays() {
    final today = DateTime.now();
    return List.generate(5, (i) {
      final date = today.add(Duration(days: i + 2));
      return HomeWeekDay(
        filterKey: _weekdayFilterKeys[date.weekday - 1],
        date: DateTime(date.year, date.month, date.day),
      );
    });
  }
}
