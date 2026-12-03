import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/feat/home/controller/expandable_section_controller.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/home/widgets/home_event_split_section.dart';
import 'package:template_c/feat/home/widgets/listing/listing_family_key.dart';

class HomeSingleDayView extends BaseStatelessWidget {
  final String filterKey;
  final String sectionTitle;
  final String interestTitle;
  final String othersTitle;
  final DateTime dateFrom;
  final DateTime dateTo;

  /// Formatted date shown once above the section(s) (e.g. "Mo, 19 Jan 26"),
  /// matching the date that used to appear on the pre-split header.
  final String dateLabel;

  /// Forwarded to [HomeEventSplitSection.showBanner].
  final bool showBanner;

  const HomeSingleDayView({
    super.key,
    required this.filterKey,
    required this.sectionTitle,
    required this.interestTitle,
    required this.othersTitle,
    required this.dateFrom,
    required this.dateTo,
    required this.dateLabel,
    this.showBanner = true,
  });

  /// Today — dates resolved at build time so it stays correct across midnight
  static HomeSingleDayView today() {
    final date = DateTime.now();
    return HomeSingleDayView(
      key: const ValueKey('heute'),
      filterKey: 'heute',
      sectionTitle: 'home_today_events'.tr,
      interestTitle: 'home_today_events_interests'.tr,
      othersTitle: 'home_more_events_today'.tr,
      dateFrom: DateTime(date.year, date.month, date.day, 00, 00, 00),
      dateTo: DateTime(date.year, date.month, date.day, 23, 59, 59),
      dateLabel: formatTabDate(date),
    );
  }

  /// Tomorrow
  static HomeSingleDayView tomorrow() {
    final date = DateTime.now().add(const Duration(days: 1));
    return HomeSingleDayView(
      key: const ValueKey('morgen'),
      filterKey: 'morgen',
      sectionTitle: 'home_tomorrow_events'.tr,
      interestTitle: 'home_tomorrow_events_interests'.tr,
      othersTitle: 'home_more_events_tomorrow'.tr,
      dateFrom: DateTime(date.year, date.month, date.day, 00, 00, 00),
      dateTo: DateTime(date.year, date.month, date.day, 23, 59, 59),
      dateLabel: formatTabDate(date),
    );
  }

  /// One of the 5 rolling "Seven Days" day-tab screens (Sunday, Monday, …),
  /// identical in layout to [today]/[tomorrow].
  static HomeSingleDayView forDate(DateTime date, {required String filterKey}) {
    final weekdayLabel = 'home_weekday_$filterKey'.tr;
    return HomeSingleDayView(
      key: ValueKey(filterKey),
      filterKey: filterKey,
      sectionTitle: '${'home_events_on'.tr} $weekdayLabel',
      interestTitle:
          '${'home_events_on_interests_prefix'.tr} $weekdayLabel '
          '${'home_events_on_interests_suffix'.tr}',
      othersTitle: '${'home_more_events_on'.tr} $weekdayLabel',
      dateFrom: DateTime(date.year, date.month, date.day, 00, 00, 00),
      dateTo: DateTime(date.year, date.month, date.day, 23, 59, 59),
      dateLabel: formatTabDate(date),
    );
  }

  /// Custom date range from calendar picker — same split layout as Today,
  /// without the word "Today" in the header. Titles stay plain (no date
  /// baked in) since the date is already shown via [dateLabel].
  static HomeSingleDayView customRange(DateTimeRange range) {
    final from = range.start;
    final to = range.end;
    final isSingleDay =
        from.year == to.year && from.month == to.month && from.day == to.day;
    String pad(int n) => n.toString().padLeft(2, '0');
    final key =
        'custom_${from.year}${pad(from.month)}${pad(from.day)}'
        '_${to.year}${pad(to.month)}${pad(to.day)}';
    final label = isSingleDay
        ? formatTabDate(from)
        : '${formatTabDate(from)} – ${formatTabDate(to)}';
    return HomeSingleDayView(
      key: ValueKey(key),
      filterKey: key,
      sectionTitle: 'home_all_events'.tr,
      interestTitle: 'home_events_from_interests'.tr,
      othersTitle: 'home_more_events'.tr,
      dateFrom: DateTime(from.year, from.month, from.day, 00, 00, 00),
      dateTo: DateTime(to.year, to.month, to.day, 23, 59, 59),
      dateLabel: label,
    );
  }

  /// Returns a copy with [showBanner] overridden.
  HomeSingleDayView copyWithBanner(bool showBanner) => HomeSingleDayView(
    key: key,
    filterKey: filterKey,
    sectionTitle: sectionTitle,
    interestTitle: interestTitle,
    othersTitle: othersTitle,
    dateFrom: dateFrom,
    dateTo: dateTo,
    dateLabel: dateLabel,
    showBanner: showBanner,
  );

  String get _familyKey => ListingFamilyKey.dayEvents(filterKey);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasInterests = ref.watch(homeControllerProvider).hasSelectedInterests;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        24.verticalSpace,
        HomeEventSplitSection(
          key: ValueKey(_familyKey),
          dayKey: filterKey,
          dateFrom: dateFrom,
          dateTo: dateTo,
          hasInterests: hasInterests,
          interestTitle: interestTitle,
          othersTitle: othersTitle,
          unsplitTitle: sectionTitle,
          dateLabel: dateLabel,
          showBanner: showBanner,
        ),
        SizedBox(height: 120.h),
      ],
    );
  }

  /// Called by [HomeScreen]'s shared `RefreshIndicator` when this is the
  /// active tab.
  Future<void> refresh(WidgetRef ref) async {
    await Future.wait([
      ref
          .read(
            expandableSectionControllerProvider(
              ListingFamilyKey.interestSection(filterKey),
            ).notifier,
          )
          .refresh(),
      ref
          .read(
            expandableSectionControllerProvider(
              ListingFamilyKey.othersSection(filterKey),
            ).notifier,
          )
          .refresh(),
    ]);
  }
}
