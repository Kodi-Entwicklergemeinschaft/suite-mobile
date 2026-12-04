import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../feat/listing/data/models/listing_model.dart';
import 'package:intl/intl.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';
import 'package:template_b/routes/app_routes.dart';

String formatDate(String dateStr) {
  try {
    final utcDate = DateTime.parse(dateStr);
    final DateTime date = utcDate.toLocal();
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  } catch (e) {
    return dateStr;
  }
}

/// Format datetime string to dd.mm.yyyy hh:mm format
/// Example: "2024-01-15T14:30:00" -> "15.01.2024 14:30"
String formatDateTime(String dateStr) {
  try {
    final utcDate = DateTime.parse(dateStr);
    final DateTime date = utcDate.toLocal();
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  } catch (e) {
    return dateStr;
  }
}

/// Format a single time as hh:mm in local time
String formatTime(String dateStr) {
  try {
    final date = DateTime.parse(dateStr).toLocal();
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  } catch (e) {
    return dateStr;
  }
}

/// Format an upcoming-occurrence row for a recurring listing:
/// "04.10.2026 11:00 - 12:00" if start/end differ, else just the start
/// datetime. Falls back to whichever side is present if the other is null.
String formatUpcomingOccurrence(String? startDate, String? endDate) {
  if (startDate == null || startDate.isEmpty) {
    return endDate != null ? formatDateTime(endDate) : '';
  }
  if (endDate == null || endDate.isEmpty || endDate == startDate) {
    return formatDateTime(startDate);
  }
  return '${formatDateTime(startDate)} - ${formatTime(endDate)}';
}

Color getTagColor(String? hexColor) {
  try {
    return hexColor == null
        ? Colors.grey
        : Color(int.parse(hexColor.replaceFirst('#', '0xff')));
  } catch (e) {
    return Colors.grey;
  }
}

/// Get date range string showing start and end dates if available
/// For events with event dates: "15.01.2026 - 31.03.2026"
/// For single day events: "15.01.2026"
/// Falls back to creation date if no event dates are available
String? getDateRange(ListingModel listing) {
  // For events with event dates
  if (listing.eventStart != null && listing.eventStart!.isNotEmpty) {
    final startDate = formatDate(listing.eventStart!);

    // If end date exists and is different from start date, show range
    if (listing.eventEnd != null && listing.eventEnd!.isNotEmpty) {
      final endDate = formatDate(listing.eventEnd!);
      if (startDate != endDate) {
        return '$startDate - $endDate';
      }
    }

    return startDate;
  }
  // Fallback to publish date only
  if (listing.publishAt != null && listing.publishAt!.isNotEmpty) {
    return formatDate(listing.publishAt!);
  }
  // Fallback to creation date
  if (listing.createdAt != null && listing.createdAt!.isNotEmpty) {
    return formatDate(listing.createdAt!);
  }

  return null;
}

/// Single entry point for a listing card tap. Dispatches the listing's
/// backend [ListingModel.action] through [TemplateBHandler] when present
/// (e.g. `url_webview`, or `feature` → `listing_detail`); otherwise pushes
/// the detail screen directly.
///
/// The listing id travels as `listingId` in the navigation context so a
/// `feature` action targeting `listing_detail` resolves to this listing via
/// [ListingDetailScreenParams.fromRawConfig].
void openListing(BuildContext context, WidgetRef ref, ListingModel listing) {
  final id = listing.id;
  final action = listing.action;

  if (action == null) {
    if (id == null || id.isEmpty) return;
    context.pushNamed(
      AppRouteConstants.featureListingDetail.name,
      extra: ListingDetailScreenParams(listingId: id),
    );
    return;
  }

  ref
      .read(templateBHandlerProvider)
      .executeAction(
        context,
        action,
        title: listing.title,
        navigationContext: {if (id != null && id.isNotEmpty) 'listingId': id},
      );
}

/// Shares a listing's title, description, date, address, and link via the
/// native share sheet. Pass [context] so that on iOS the share sheet can be
/// anchored to the calling widget's position.
///
/// [summary] may contain HTML (as returned by the backend for rich listing
/// descriptions); tags are stripped before sharing since the native share
/// sheet only accepts plain text.
Future<void> shareListing({
  required String title,
  String? summary,
  String? url,
  String? dateRange,
  String? address,
  BuildContext? context,
}) async {
  final plainSummary = summary != null ? _stripHtml(summary).trim() : '';
  final trimmedDateRange = dateRange?.trim() ?? '';
  final trimmedAddress = address?.trim() ?? '';
  final trimmedUrl = url?.trim() ?? '';

  final parts = <String>[
    '${'checkThisListing'.tr}: $title',
    if (plainSummary.isNotEmpty) plainSummary,
    if (trimmedDateRange.isNotEmpty) '${'filterByDate'.tr}: $trimmedDateRange',
    if (trimmedAddress.isNotEmpty) '${'address'.tr}: $trimmedAddress',
    if (trimmedUrl.isNotEmpty) '${'otherInfo'.tr}: $trimmedUrl',
  ];

  Rect origin = _screenCenterRect();

  if (context != null) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size != Size.zero) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
  }

  await Share.share(parts.join('\n\n'), sharePositionOrigin: origin);
}

String _stripHtml(String value) {
  return value
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>', multiLine: true), '');
}

Rect _screenCenterRect() {
  final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
  if (view == null) return const Rect.fromLTWH(100, 100, 200, 200);
  final size = view.physicalSize / view.devicePixelRatio;
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 1,
    height: 1,
  );
}

/// Thin adapter: unpacks a [ListingModel] into the primitive shape
/// [addEventsToDeviceCalendar] (shared, in `common_components`) expects. All
/// actual calendar logic — permission, calendar picker, dedup, batching —
/// lives in the shared service so it isn't duplicated per template.
///
/// Recurring ([ListingModel.isRecurring] true with non-empty
/// [ListingModel.upcomingDates]) takes precedence: every occurrence is added
/// in one calendar-picker interaction.
///
/// Otherwise a single event is added from [ListingModel.eventStart]/
/// [eventEnd]. When [ListingModel.eventEnd] is missing, the event end
/// defaults to the *next* day at 00:00 (not the same day) — same-day
/// midnight would land before the start time and produce an invalid event.
Future<void> addListingToCalendar(
  BuildContext context,
  ListingModel listing,
) async {
  final id = listing.id ?? '';
  final title = listing.title ?? '';
  final description = listing.summary;
  final dates = listing.upcomingDates;

  if (listing.isRecurring == true && dates != null && dates.isNotEmpty) {
    final occurrences = dates
        .where((d) => d.startDate != null && d.startDate!.isNotEmpty)
        .map((d) {
          final start = DateTime.tryParse(d.startDate!)?.toLocal();
          if (start == null) return null;
          final end = (d.endDate?.isNotEmpty == true)
              ? DateTime.tryParse(d.endDate!)?.toLocal()
              : null;
          return DeviceCalendarOccurrence(start: start, end: end);
        })
        .whereType<DeviceCalendarOccurrence>()
        .toList();

    if (occurrences.isEmpty) return;

    await addEventsToDeviceCalendar(
      context: context,
      eventId: id,
      title: title,
      description: description,
      occurrences: occurrences,
      location: listing.address,
    );
    return;
  }

  final startStr = listing.eventStart;
  if (startStr == null || startStr.isEmpty) return;
  final start = DateTime.tryParse(startStr)?.toLocal();
  if (start == null) return;

  final endStr = listing.eventEnd;
  final end = (endStr != null && endStr.isNotEmpty)
      ? DateTime.tryParse(endStr)?.toLocal()
      : DateTime(start.year, start.month, start.day + 1);

  await addEventsToDeviceCalendar(
    context: context,
    eventId: id,
    title: title,
    description: description,
    occurrences: [DeviceCalendarOccurrence(start: start, end: end)],
    location: listing.address,
  );
}

/// Passive "already added" check for [listing] — see
/// [isListingInDeviceCalendar]. Safe to call on every screen load; never
/// requests permission or shows UI.
Future<bool> isListingAddedToCalendar(ListingModel listing) {
  return isListingInDeviceCalendar(eventId: listing.id ?? '');
}

/// Removes every calendar event added for [listing] (single event or every
/// recurring occurrence) — see [removeListingFromDeviceCalendar].
Future<void> removeListingFromCalendar(
  BuildContext context,
  ListingModel listing,
) async {
  await removeListingFromDeviceCalendar(
    context: context,
    eventId: listing.id ?? '',
  );
}

/// Launch URL (phone, email, or web)
/// Handles tel:, mailto:, and https:// URIs
Future<void> launchUrlUtil(String url) async {
  try {
    Uri uri;

    // Handle phone numbers
    if (url.startsWith('tel:')) {
      uri = Uri.parse(url);
    }
    // Handle email addresses - use proper Uri construction
    else if (url.startsWith('mailto:')) {
      // Remove 'mailto:' prefix to get just the email
      final email = url.substring(7);
      uri = Uri(scheme: 'mailto', path: email);
    }
    // Handle regular URLs
    else {
      String urlString = url;
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      uri = Uri.parse(urlString);
    }

    // Launch the URL without checking canLaunchUrl first
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (e) {
    debugPrint('Error launching URL: $url - $e');
  }
}
