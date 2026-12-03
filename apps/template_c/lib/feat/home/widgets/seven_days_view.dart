import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/feat/home/constants/home_screen_constant.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/home/widgets/banner_widget.dart';
import 'package:template_c/feat/home/widgets/home_single_day_view.dart';
import 'package:template_c/feat/home/widgets/seven_days_preview_row.dart';

/// The "Sieben Tage" overview: 7 day sections (Today, Tomorrow, then 5
/// rolling days), each a flat horizontal event preview. Tapping a heading
/// opens that day's existing [HomeSingleDayView] via [onOpenDay].
class SevenDaysView extends BaseStatelessWidget {
  final ValueChanged<HomeSingleDayView> onOpenDay;

  const SevenDaysView({super.key, required this.onOpenDay});

  /// The 7 days this view renders, exposed so [HomeScreen] can refresh them.
  static List<({String dayKey, DateTime date})> days() {
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));
    return [
      (dayKey: 'heute', date: DateTime(today.year, today.month, today.day)),
      (
        dayKey: 'morgen',
        date: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
      ),
      for (final day in HomeWeekDay.rollingDays())
        (dayKey: day.filterKey, date: day.date),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeControllerProvider);
    final hasInterests = homeState.hasSelectedInterests;
    final allDays = days();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        24.verticalSpace,
        for (int i = 0; i < allDays.length; i++) ...[
          SevenDaysPreviewRow(
            key: ValueKey('seven_days_${allDays[i].dayKey}'),
            dayKey: allDays[i].dayKey,
            dateFrom: DateTime(
              allDays[i].date.year,
              allDays[i].date.month,
              allDays[i].date.day,
              0,
              0,
              0,
            ),
            dateTo: DateTime(
              allDays[i].date.year,
              allDays[i].date.month,
              allDays[i].date.day,
              23,
              59,
              59,
            ),
            hasInterests: hasInterests,
            title: _titleFor(allDays[i].dayKey),
            dateLabel: formatTabDate(allDays[i].date),
            onHeadingTap: () =>
                onOpenDay(_dayViewFor(allDays[i].dayKey, allDays[i].date)),
            onCardTap: (model, familyKey) => openListingDetail(
              context,
              ref,
              model,
              familyKey: familyKey,
              referenceDate: allDays[i].date,
            ),
          ),
          // Same divider as home_default_view.dart:48 (60.h above + below).
          if (i < allDays.length - 1) Divider(height: 120.h, thickness: 8.h),
        ],
        // No gap before the banner — matches home_default_view.dart:58-65.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: HeadlineBannerWidget(onActionTap: () {}),
        ),
        SizedBox(height: 120.h),
      ],
    );
  }

  String _titleFor(String dayKey) {
    switch (dayKey) {
      case 'heute':
        return 'home_today_events'.tr;
      case 'morgen':
        return 'home_tomorrow_events'.tr;
      default:
        return '${'home_events_on'.tr} ${'home_weekday_$dayKey'.tr}';
    }
  }

  HomeSingleDayView _dayViewFor(String dayKey, DateTime date) {
    switch (dayKey) {
      case 'heute':
        return HomeSingleDayView.today();
      case 'morgen':
        return HomeSingleDayView.tomorrow();
      default:
        return HomeSingleDayView.forDate(date, filterKey: dayKey);
    }
  }
}
