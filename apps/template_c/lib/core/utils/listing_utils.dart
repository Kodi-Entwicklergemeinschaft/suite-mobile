import 'package:common_components/common_components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/model/action_response_model.dart';
import 'package:template_c/feat/handler/template_c_handler.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';
import 'package:template_c/router/route_constant.dart';

// All datetime formatting delegates to DateTimeHelper from common_components.
// nameInitials is unrelated to datetime and lives here.

/// Injects device-resolved values into [filter] based on its [deviceParams] set
/// and backward-compat [requireLatLong] / [requireEventStart] flags.
///
/// Resolution order:
///   1. deviceParams (precise — backend controls exactly which fields are sent)
///   2. requireLatLong / requireEventStart (blunt flags for non-API callers)
ListingFilterModel injectDeviceValues(
  ListingFilterModel filter,
  PreferenceManager pref,
) {
  final dp = filter.deviceParams;

  if (dp.contains('latitude')) {
    filter = filter.copyWith(latitude: pref.getDouble(StorageKeys.lat));
  }
  if (dp.contains('longitude')) {
    filter = filter.copyWith(longitude: pref.getDouble(StorageKeys.long));
  }
  if (dp.contains('radiusMeters')) {
    filter = filter.copyWith(
      radiusMeters: (pref.getDouble(StorageKeys.radius) * 1000).toInt(),
    );
  }
  if (dp.contains('eventStartFrom')) {
    filter = filter.copyWith(eventStartFrom: DateTime.now());
  }

  if (filter.requireLatLong && dp.isEmpty) {
    filter = filter.copyWith(
      latitude: pref.getDouble(StorageKeys.lat),
      longitude: pref.getDouble(StorageKeys.long),
      radiusMeters: (pref.getDouble(StorageKeys.radius) * 1000).toInt(),
    );
  }
  if (filter.requireEventStart && !dp.contains('eventStartFrom')) {
    filter = filter.copyWith(eventStartFrom: DateTime.now());
  }

  return filter;
}

/// "Mo, 19 Jan 26"
String formatTabDate(DateTime date) => DateTimeHelper.formatTabDate(date);

/// Abbreviated month name, e.g. "Mär"
String monthAbbr(int month) => DateTimeHelper.monthAbbr(month);

/// Full month name, e.g. "März"
String monthFull(int month) => DateTimeHelper.monthFull(month);

/// "Monday, 09 January 2026"
String formatSelectedDate(DateTime date) =>
    DateTimeHelper.formatSelectedDate(date);

/// "Thursday 21. March 2026"
String formatEventDateFull(DateTime? dt) =>
    DateTimeHelper.formatEventDateFull(dt);

/// "11:00 – 20:00"
String formatEventTime(DateTime? start, [DateTime? end]) =>
    DateTimeHelper.formatEventTime(start, end);

/// "Until 12.05.26"
String formatBisDate(DateTime? dt) => DateTimeHelper.formatBisDate(dt);

/// "01.04 – 15.04"
String formatDateRangeLabel(DateTime start, DateTime end) =>
    DateTimeHelper.formatDateRangeLabel(start, end);

/// "Thu. 21.5.26" or "Thu. 21.5.26 – Sat. 23.5.26"
String formatEventDateRange(DateTime? start, [DateTime? end]) =>
    DateTimeHelper.formatEventDateRange(start, end);

/// "Thu. 21 May, 11:00 – 20:00"
String formatEventDate(DateTime? start, [DateTime? end]) =>
    DateTimeHelper.formatEventDate(start, end);

/// Builds a [CommonImage] for a listing using [ListingModel.resolvedImageUrl]
/// as the primary source and [ListingModel.imageFallback] as the error fallback.
/// Centralises the hero → category-fallback → error-widget logic in one place.
Widget buildListingImage(
  ListingModel model, {
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
}) {
  final src = model.resolvedImageUrl ?? '';
  final fallback = model.imageFallback;
  return CommonImage(
    imagePath: src,
    fit: fit,
    width: width,
    height: height,
    errorWidget: fallback != null
        ? (ctx, err, st) => CommonImage(
            imagePath: fallback,
            fit: fit,
            width: width,
            height: height,
          )
        : null,
  );
}

/// The best available date for a listing — used for badge day/month display.
///
/// For multi-day events (both [ListingModel.eventStart] and
/// [ListingModel.eventEnd] present, spanning different days), the badge
/// tracks [referenceDate] — the day currently being viewed/queried — instead
/// of staying pinned to eventStart:
///   - referenceDate before eventStart → eventStart (event hasn't begun yet)
///   - referenceDate within [eventStart, eventEnd] → referenceDate
///   - referenceDate after event End → eventEnd (event has already finished)
/// The date-range/time subtitles (see [getDateRange], [formatEventTime])
/// are unaffected by this and always show the fixed eventStart–eventEnd span.
///
/// Falls back to eventStart, then publishAt, then createdAt when
/// [referenceDate] is null or the event is single-day.
DateTime? resolvedBadgeDate(ListingModel listing, {DateTime? referenceDate}) {
  final start = listing.eventStart;
  final end = listing.eventEnd;
  if (start != null &&
      end != null &&
      referenceDate != null &&
      !DateTimeHelper.isSameDay(start, end)) {
    final refDay = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    if (refDay.isBefore(startDay)) return start;
    if (refDay.isAfter(endDay)) return end;
    return referenceDate;
  }
  return start ?? listing.publishAt ?? listing.createdAt;
}

/// Date range string for a listing card/detail.
///
/// Priority:
///   1. eventStart (+ eventEnd if different day) → "Thu. 21.5.26" or "Thu. 21.5.26 – Sat. 23.5.26"
///   2. publishAt  → single date
///   3. createdAt  → single date
///   4. null       → caller decides whether to hide the date row
String? getDateRange(ListingModel listing) {
  if (listing.eventStart != null) {
    final range = formatEventDateRange(listing.eventStart, listing.eventEnd);
    if (range.isNotEmpty) return range;
  }
  if (listing.publishAt != null) {
    final range = formatEventDateRange(listing.publishAt);
    if (range.isNotEmpty) return range;
  }
  if (listing.createdAt != null) {
    final range = formatEventDateRange(listing.createdAt);
    if (range.isNotEmpty) return range;
  }
  return null;
}

/// Single entry point for a listing card tap. Dispatches through
/// [TemplateCHandler] when the listing carries a backend [ListingModel.action];
/// otherwise falls back to today's direct push to the detail route.
///
/// Every listing card tap site should call this instead of hand-rolling the
/// null-check/fallback/dispatch sequence itself.
void openListingDetail(
  BuildContext context,
  WidgetRef ref,
  ListingModel listing, {
  required String familyKey,
  DateTime? referenceDate,
}) {
  final id = listing.id;
  if (id == null || id.isEmpty) return;

  // Construction sites / citizen participation: no detail screen, no webview.
  // Only the card's "To map" / "More info" links navigate.
  if (!listing.isCardTappable) return;

  // A missing action, or the old-shape participation webview (see
  // [ListingModelNavigation.moreActions]), always means the detail screen.
  final action = listing.action;
  if (action == null || action.isLegacyParticipation) {
    context.pushNamed(
      RouteConstant.listingDetail.name,
      queryParameters: {
        'id': id,
        if (familyKey.isNotEmpty) 'familyKey': familyKey,
        if (referenceDate != null)
          'referenceDate': referenceDate.toIso8601String(),
      },
    );
    return;
  }

  ref
      .read(templateCHandlerProvider)
      .executeAction(
        context,
        action,
        navigationContext: listing.buildNavigationContext(
          familyKey: familyKey,
          referenceDate: referenceDate,
        ),
      );
}

/// Runs one of the listing's secondary card links (`action.more[key]`), e.g.
/// "To map" (`poi`) or "More info" (`participation`).
///
/// The `poi` link also tells the map which listing to focus: its id and
/// coordinates (so the first fetch covers the marker) and its category (so
/// the matching filter chip is on).
void openListingMore(
  BuildContext context,
  WidgetRef ref,
  ListingModel listing,
  String key,
) {
  final more = listing.moreActions[key];
  if (more == null) return;

  Map<String, String>? navigationContext;
  if (more.target == RouteConstant.poi.name) {
    final id = listing.id;
    final lat = listing.geoLat;
    final lng = listing.geoLng;
    final categorySlug = listing.subcategorySlug ?? listing.categorySlug;
    navigationContext = {
      if (id != null && id.isNotEmpty) 'focusId': id,
      if (lat != null && lng != null) ...{
        'lat': lat.toString(),
        'lng': lng.toString(),
      },
      if (categorySlug != null && categorySlug.isNotEmpty)
        'categorySlug': categorySlug,
    };
  }

  ref
      .read(templateCHandlerProvider)
      .executeAction(
        context,
        more,
        title: listing.title,
        navigationContext: navigationContext,
      );
}

/// Returns initials from a name, e.g. "Central Station" → "CS"
String nameInitials(String name) {
  final parts = name
      .trim()
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}
