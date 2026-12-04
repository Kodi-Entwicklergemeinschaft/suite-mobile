import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../data/models/listing_model.dart';
import '../../../../core/utils/listing_utils.dart';

/// Number of upcoming occurrences shown before the "Show more" toggle.
const int _collapsedOccurrenceCount = 3;

/// Upcoming-occurrences section for a recurring listing. Shown only when the
/// API marks the listing as recurring and returns at least one upcoming date.
class RecurringDatesWidget extends StatefulWidget {
  final ListingModel listing;

  const RecurringDatesWidget({super.key, required this.listing});

  @override
  State<RecurringDatesWidget> createState() => _RecurringDatesWidgetState();
}

class _RecurringDatesWidgetState extends State<RecurringDatesWidget> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final dates = widget.listing.upcomingDates;
    if (widget.listing.isRecurring != true || dates == null || dates.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final hasMore = dates.length > _collapsedOccurrenceCount;
    final visibleDates = _expanded
        ? dates
        : dates.take(_collapsedOccurrenceCount).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonText(
          titleText: 'recurringEvent'.tr,
          isHeader: true,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        ...visibleDates.map(
          (occurrence) => Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: CommonText(
                      titleText: formatUpcomingOccurrence(
                        occurrence.startDate,
                        occurrence.endDate,
                      ),
                      textStyle: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasMore)
          Semantics(
            button: true,
            label: _expanded ? 'showLess'.tr : 'showMore'.tr,
            child: GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: ExcludeSemantics(
                child: CommonText(
                  titleText: _expanded ? 'showLess'.tr : 'showMore'.tr,
                  textStyle: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
