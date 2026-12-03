import 'dart:developer';

import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/material.dart';
import 'package:locale/localizations.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;
import '../widgets/app_snackbar.dart';

/// Adds a single event to the device calendar. Requests permission, shows a
/// calendar picker if needed, dedups via `EventID:<eventId>` in the
/// description. Returns `true` if created.
Future<bool> addEventToDeviceCalendar({
  required BuildContext context,
  required String eventId,
  required String title,
  required DateTime startDate,
  DateTime? endDate,
  String? location,
  String? description,
}) async {
  log('[DeviceCalendar] addEventToDeviceCalendar — "$title"');

  final plugin = DeviceCalendarPlugin();
  // ── 1. Permission ──────────────────────────────────────────────────────────
  final hasPermission = await plugin.hasPermissions();
  log('[DeviceCalendar] hasPermissions: ${hasPermission.data}');

  if (hasPermission.data != true) {
    final requestResult = await plugin.requestPermissions();
    log(
      '[DeviceCalendar] requestPermissions result: isSuccess=${requestResult.isSuccess}, data=${requestResult.data}',
    );

    if (requestResult.data != true) {
      log('[DeviceCalendar] Permission denied — opening app settings');
      if (context.mounted) {
        AppSnackBar.showWarning(context, 'calendar_permission_required'.tr);
      }
      await openAppSettings();
      return false;
    }
  }

  // iOS 17+ needs a short delay after permission grant
  await Future<void>.delayed(const Duration(milliseconds: 300));

  // ── 2. Retrieve writable calendars ────────────────────────────────────────
  final calendarsResult = await plugin.retrieveCalendars();
  if (!calendarsResult.isSuccess ||
      calendarsResult.data == null ||
      calendarsResult.data!.isEmpty) {
    log('[DeviceCalendar] No calendars found');
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'no_data'.tr);
    }
    return false;
  }

  final writableCalendars =
      calendarsResult.data!.where((c) => c.isReadOnly == false).toList();

  if (writableCalendars.isEmpty) {
    log('[DeviceCalendar] No writable calendars');
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'no_data'.tr);
    }
    return false;
  }

  // ── 3. Let user pick a calendar ───────────────────────────────────────────
  if (!context.mounted) return false;

  final Calendar? targetCalendar = writableCalendars.length == 1
      ? writableCalendars.first
      : await _showCalendarPickerSheet(context, writableCalendars);

  if (targetCalendar == null) {
    log('[DeviceCalendar] User cancelled calendar selection');
    return false;
  }

  log('[DeviceCalendar] Target calendar: ${targetCalendar.name}');

  // ── 4. Duplicate check ────────────────────────────────────────────────────
  final searchStart = startDate.subtract(const Duration(days: 1));
  final searchEnd = (endDate ?? startDate).add(const Duration(days: 1));

  final eventsResult = await plugin.retrieveEvents(
    targetCalendar.id,
    RetrieveEventsParams(startDate: searchStart, endDate: searchEnd),
  );

  if (eventsResult.isSuccess && eventsResult.data != null) {
    final alreadyExists = eventsResult.data!.any(
      (e) => e.description?.contains('EventID:$eventId') ?? false,
    );
    if (alreadyExists) {
      log('[DeviceCalendar] Duplicate — event already in calendar');
      if (context.mounted) {
        AppSnackBar.showWarning(context, 'calendar_duplicate'.tr);
      }
      return false;
    }
  }

  // ── 5. Create event ───────────────────────────────────────────────────────
  final effectiveEnd = endDate ?? startDate;
  final fullDescription =
      '${description?.isNotEmpty == true ? '$description\n' : ''}EventID:$eventId';

  final event = Event(
    targetCalendar.id,
    title: title,
    description: fullDescription,
    start: TZDateTime.from(startDate, local),
    end: TZDateTime.from(effectiveEnd, local),
    location: location,
  );

  final createResult = await plugin.createOrUpdateEvent(event);
  log(
    '[DeviceCalendar] Create result: isSuccess=${createResult?.isSuccess}, '
    'data=${createResult?.data}, errors=${createResult?.errors}',
  );

  if (createResult?.isSuccess == true && createResult?.data != null) {
    log('[DeviceCalendar] ✓ Event created with id: ${createResult!.data}');
    if (context.mounted) {
      AppSnackBar.showSuccess(context, 'calendar_event_added'.tr);
    }
    return true;
  }

  log('[DeviceCalendar] ✗ Failed to create event');
  if (context.mounted) {
    AppSnackBar.showError(context, 'error'.tr);
  }
  return false;
}

/// String-based wrapper around [addEventToDeviceCalendar] for raw ISO-8601
/// API dates.
Future<bool> addEventToDeviceCalendarFromStrings({
  required BuildContext context,
  required String eventId,
  required String title,
  String? eventStart,
  String? eventEnd,
  String? location,
  String? description,
}) async {
  final start = eventStart != null ? DateTime.tryParse(eventStart) : null;

  if (start == null) {
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'calendar_no_event_date'.tr);
    }
    return false;
  }

  final end = (eventEnd != null && eventEnd.isNotEmpty)
      ? DateTime.tryParse(eventEnd) ?? start
      : start;

  return await addEventToDeviceCalendar(
    context: context,
    eventId: eventId,
    title: title,
    startDate: start.toLocal(),
    endDate: end.toLocal(),
    location: location,
    description: description,
  );
}

/// One occurrence's start/end for [addEventsToDeviceCalendar].
class DeviceCalendarOccurrence {
  final DateTime start;
  final DateTime? end;

  const DeviceCalendarOccurrence({required this.start, this.end});
}

/// Adds multiple occurrences in one permission/calendar-picker interaction
/// (not one per occurrence). All tagged `EventID:<eventId>`. Returns count
/// created.
Future<int> addEventsToDeviceCalendar({
  required BuildContext context,
  required String eventId,
  required String title,
  required List<DeviceCalendarOccurrence> occurrences,
  String? location,
  String? description,
}) async {
  log(
    '[DeviceCalendar] addEventsToDeviceCalendar — "$title" '
    '(${occurrences.length} occurrence(s))',
  );

  if (occurrences.isEmpty) return 0;

  final plugin = DeviceCalendarPlugin();
  final hasPermission = await plugin.hasPermissions();

  if (hasPermission.data != true) {
    final requestResult = await plugin.requestPermissions();
    if (requestResult.data != true) {
      log('[DeviceCalendar] Permission denied — opening app settings');
      if (context.mounted) {
        AppSnackBar.showWarning(context, 'calendar_permission_required'.tr);
      }
      await openAppSettings();
      return 0;
    }
  }

  await Future<void>.delayed(const Duration(milliseconds: 300));

  final calendarsResult = await plugin.retrieveCalendars();
  if (!calendarsResult.isSuccess ||
      calendarsResult.data == null ||
      calendarsResult.data!.isEmpty) {
    log('[DeviceCalendar] No calendars found');
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'no_data'.tr);
    }
    return 0;
  }

  final writableCalendars =
      calendarsResult.data!.where((c) => c.isReadOnly == false).toList();

  if (writableCalendars.isEmpty) {
    log('[DeviceCalendar] No writable calendars');
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'no_data'.tr);
    }
    return 0;
  }

  if (!context.mounted) return 0;

  final Calendar? targetCalendar = writableCalendars.length == 1
      ? writableCalendars.first
      : await _showCalendarPickerSheet(context, writableCalendars);

  if (targetCalendar == null) {
    log('[DeviceCalendar] User cancelled calendar selection');
    return 0;
  }

  // One scan covering every occurrence, instead of one per occurrence.
  final earliestStart =
      occurrences.map((o) => o.start).reduce((a, b) => a.isBefore(b) ? a : b);
  final latestEnd = occurrences
      .map((o) => o.end ?? o.start)
      .reduce((a, b) => a.isAfter(b) ? a : b);

  final eventsResult = await plugin.retrieveEvents(
    targetCalendar.id,
    RetrieveEventsParams(
      startDate: earliestStart.subtract(const Duration(days: 1)),
      endDate: latestEnd.add(const Duration(days: 1)),
    ),
  );
  final alreadyExists = eventsResult.isSuccess &&
      eventsResult.data != null &&
      eventsResult.data!.any(
        (e) => e.description?.contains('EventID:$eventId') ?? false,
      );

  if (alreadyExists) {
    log('[DeviceCalendar] Duplicate — listing already in calendar');
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'calendar_duplicate'.tr);
    }
    return 0;
  }

  final fullDescription =
      '${description?.isNotEmpty == true ? '$description\n' : ''}EventID:$eventId';

  var addedCount = 0;
  for (final occurrence in occurrences) {
    final effectiveEnd = occurrence.end ?? occurrence.start;

    final event = Event(
      targetCalendar.id,
      title: title,
      description: fullDescription,
      start: TZDateTime.from(occurrence.start, local),
      end: TZDateTime.from(effectiveEnd, local),
      location: location,
    );

    final createResult = await plugin.createOrUpdateEvent(event);
    if (createResult?.isSuccess == true && createResult?.data != null) {
      addedCount++;
    } else {
      log(
        '[DeviceCalendar] ✗ Failed to add occurrence ${occurrence.start}: '
        '${createResult?.errors}',
      );
    }
  }

  log('[DeviceCalendar] Added $addedCount/${occurrences.length} occurrence(s)');
  if (context.mounted) {
    if (addedCount > 0) {
      AppSnackBar.showSuccess(context, 'calendar_event_added'.tr);
    } else {
      AppSnackBar.showError(context, 'error'.tr);
    }
  }
  return addedCount;
}

/// Passive check for an `EventID:<eventId>` event. Never requests
/// permission or shows UI — safe on every screen load.
Future<bool> isListingInDeviceCalendar({required String eventId}) async {
  final plugin = DeviceCalendarPlugin();

  final hasPermission = await plugin.hasPermissions();
  if (hasPermission.data != true) return false;

  await Future<void>.delayed(const Duration(milliseconds: 300));

  final calendarsResult = await plugin.retrieveCalendars();
  if (!calendarsResult.isSuccess || calendarsResult.data == null) {
    return false;
  }

  final writableCalendars =
      calendarsResult.data!.where((c) => c.isReadOnly == false).toList();

  for (final calendar in writableCalendars) {
    final eventsResult = await plugin.retrieveEvents(
      calendar.id,
      RetrieveEventsParams(
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        endDate: DateTime.now().add(const Duration(days: 730)),
      ),
    );

    if (eventsResult.isSuccess && eventsResult.data != null) {
      final found = eventsResult.data!.any(
        (e) => e.description?.contains('EventID:$eventId') ?? false,
      );
      if (found) return true;
    }
  }

  return false;
}

/// Deletes every `EventID:<eventId>` event across all writable calendars.
/// Requests permission if needed. Returns count deleted.
Future<int> removeListingFromDeviceCalendar({
  required BuildContext context,
  required String eventId,
}) async {
  final plugin = DeviceCalendarPlugin();

  final hasPermission = await plugin.hasPermissions();
  if (hasPermission.data != true) {
    final requestResult = await plugin.requestPermissions();
    if (requestResult.data != true) {
      if (context.mounted) {
        AppSnackBar.showWarning(context, 'calendar_permission_required'.tr);
      }
      return 0;
    }
  }

  await Future<void>.delayed(const Duration(milliseconds: 300));

  final calendarsResult = await plugin.retrieveCalendars();
  if (!calendarsResult.isSuccess || calendarsResult.data == null) {
    if (context.mounted) {
      AppSnackBar.showWarning(context, 'no_data'.tr);
    }
    return 0;
  }

  final writableCalendars =
      calendarsResult.data!.where((c) => c.isReadOnly == false).toList();

  var deletedCount = 0;
  for (final calendar in writableCalendars) {
    final eventsResult = await plugin.retrieveEvents(
      calendar.id,
      RetrieveEventsParams(
        startDate: DateTime.now().subtract(const Duration(days: 365)),
        endDate: DateTime.now().add(const Duration(days: 730)),
      ),
    );
    if (!eventsResult.isSuccess || eventsResult.data == null) continue;

    final matchingEventIds = eventsResult.data!
        .where((e) => e.description?.contains('EventID:$eventId') ?? false)
        .map((e) => e.eventId)
        .whereType<String>()
        .toSet();

    for (final id in matchingEventIds) {
      final deleteResult = await plugin.deleteEvent(calendar.id, id);
      if (deleteResult.isSuccess == true) deletedCount++;
    }
  }

  if (context.mounted) {
    if (deletedCount > 0) {
      AppSnackBar.showSuccess(context, 'calendar_events_removed'.tr);
    } else {
      AppSnackBar.showWarning(context, 'calendar_no_events_found'.tr);
    }
  }
  return deletedCount;
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal helpers
// ─────────────────────────────────────────────────────────────────────────────

Future<Calendar?> _showCalendarPickerSheet(
  BuildContext context,
  List<Calendar> calendars,
) {
  return showModalBottomSheet<Calendar>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'calendar_picker_title'.tr,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
            const Divider(height: 1),
            ...calendars.map(
              (cal) => ListTile(
                leading: cal.color != null
                    ? CircleAvatar(
                        backgroundColor: Color(cal.color!),
                        radius: 10,
                      )
                    : const Icon(Icons.calendar_today_outlined),
                title: Text(cal.name ?? ''),
                subtitle:
                    cal.accountName != null ? Text(cal.accountName!) : null,
                onTap: () => Navigator.of(ctx).pop(cal),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
