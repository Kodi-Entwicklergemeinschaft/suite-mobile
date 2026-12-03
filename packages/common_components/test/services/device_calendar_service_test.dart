import 'dart:convert';

import 'package:common_components/src/services/device_calendar_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

const _calendarChannel = MethodChannel(
  'plugins.builttoroam.com/device_calendar',
);
const _permissionChannel = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);

class _CalendarBackend {
  bool hasPermission = true;
  bool grantOnRequest = true;
  List<Map<String, Object?>> calendars = [
    {'id': 'cal-1', 'name': 'Personal', 'isReadOnly': false},
  ];
  List<Map<String, Object?>> events = [];
  bool createSucceeds = true;
  bool deleteSucceeds = true;

  final calls = <MethodCall>[];
  final createArgs = <Map<Object?, Object?>>[];

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'hasPermissions':
        return hasPermission;
      case 'requestPermissions':
        return grantOnRequest;
      case 'retrieveCalendars':
        return jsonEncode(calendars);
      case 'retrieveEvents':
        return jsonEncode(events);
      case 'createOrUpdateEvent':
        createArgs.add(call.arguments as Map<Object?, Object?>);
        return createSucceeds ? 'new-event' : null;
      case 'deleteEvent':
        return deleteSucceeds;
      default:
        return null;
    }
  }
}

Widget _host(void Function(BuildContext) onContext) {
  return Scaffold(
    body: Builder(
      builder: (context) {
        onContext(context);
        return const SizedBox.shrink();
      },
    ),
  );
}

void main() {
  late _CalendarBackend backend;

  setUpAll(() async {
    await initWidgetHarness();
  });

  setUp(() {
    backend = _CalendarBackend();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_calendarChannel, backend.handle);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionChannel, (call) async => true);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_calendarChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionChannel, null);
  });

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidgetApp(_host((c) => context = c));
    return context;
  }

  group('addEventToDeviceCalendar', () {
    testWidgets('creates an event on the only writable calendar', (
      tester,
    ) async {
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '42',
        title: 'Cleanup day',
        startDate: DateTime(2026, 5, 1, 9),
        endDate: DateTime(2026, 5, 1, 11),
        location: 'Park',
        description: 'Bring gloves',
      );
      await tester.pump(const Duration(milliseconds: 350));
      final added = await future;
      await tester.pump();

      expect(added, isTrue);
      expect(backend.createArgs.single['eventTitle'], 'Cleanup day');
      expect(backend.createArgs.single['eventLocation'], 'Park');
      expect(
        backend.createArgs.single['eventDescription'],
        'Bring gloves\nEventID:42',
      );
      expect(find.text('calendar_event_added'), findsOneWidget);
    });

    testWidgets('requests permission and opens settings when denied', (
      tester,
    ) async {
      backend.hasPermission = false;
      backend.grantOnRequest = false;
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      final added = await future;
      await tester.pump();

      expect(added, isFalse);
      expect(find.text('calendar_permission_required'), findsOneWidget);
      expect(
        backend.calls.map((c) => c.method),
        containsAll(['hasPermissions', 'requestPermissions']),
      );
      expect(backend.createArgs, isEmpty);
    });

    testWidgets('grants permission on request', (tester) async {
      backend.hasPermission = false;
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isTrue);
    });

    testWidgets('returns false without calendars', (tester) async {
      backend.calendars = [];
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isFalse);
      await tester.pump();
      expect(find.text('no_data'), findsOneWidget);
    });

    testWidgets('returns false when all calendars are read only', (
      tester,
    ) async {
      backend.calendars = [
        {'id': 'cal-1', 'name': 'Holidays', 'isReadOnly': true},
      ];
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isFalse);
    });

    testWidgets('skips duplicates by EventID marker', (tester) async {
      backend.events = [
        {'eventDescription': 'EventID:42', 'eventId': 'old'},
      ];
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '42',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isFalse);
      expect(backend.createArgs, isEmpty);
      await tester.pump();
      expect(find.text('calendar_duplicate'), findsOneWidget);
    });

    testWidgets('reports create failures', (tester) async {
      backend.createSucceeds = false;
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isFalse);
      await tester.pump();
      expect(find.text('error'), findsOneWidget);
    });

    testWidgets('lets the user pick among several calendars', (tester) async {
      backend.calendars = [
        {'id': 'cal-1', 'name': 'Personal', 'isReadOnly': false, 'color': 1},
        {
          'id': 'cal-2',
          'name': 'Work',
          'isReadOnly': false,
          'accountName': 'Office',
        },
      ];
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('calendar_picker_title'), findsOneWidget);
      expect(find.text('Office'), findsOneWidget);
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      expect(await future, isTrue);
      expect(backend.createArgs.single['calendarId'], 'cal-2');
    });

    testWidgets('cancelling the picker adds nothing', (tester) async {
      backend.calendars = [
        {'id': 'cal-1', 'name': 'Personal', 'isReadOnly': false},
        {'id': 'cal-2', 'name': 'Work', 'isReadOnly': false},
      ];
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        startDate: DateTime(2026, 5, 1),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Work'))).pop();
      await tester.pumpAndSettle();
      expect(await future, isFalse);
      expect(backend.createArgs, isEmpty);
    });
  });

  group('addEventToDeviceCalendarFromStrings', () {
    testWidgets('rejects missing start date', (tester) async {
      final context = await pumpHost(tester);
      final result = await addEventToDeviceCalendarFromStrings(
        context: context,
        eventId: '1',
        title: 'T',
      );
      expect(result, isFalse);
      await tester.pump();
      expect(find.text('calendar_no_event_date'), findsOneWidget);
    });

    testWidgets('parses ISO dates and defaults end to start', (tester) async {
      final context = await pumpHost(tester);
      final future = addEventToDeviceCalendarFromStrings(
        context: context,
        eventId: '9',
        title: 'T',
        eventStart: '2026-05-01T09:00:00',
        eventEnd: 'not-a-date',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isTrue);
      expect(backend.createArgs.single['eventStartDate'], isNotNull);
      expect(backend.createArgs.single['eventEndDate'], isNotNull);
    });
  });

  group('addEventsToDeviceCalendar', () {
    testWidgets('returns 0 for no occurrences', (tester) async {
      final context = await pumpHost(tester);
      final count = await addEventsToDeviceCalendar(
        context: context,
        eventId: '1',
        title: 'T',
        occurrences: const [],
      );
      expect(count, 0);
      expect(backend.calls, isEmpty);
    });

    testWidgets('adds every occurrence', (tester) async {
      final context = await pumpHost(tester);
      final future = addEventsToDeviceCalendar(
        context: context,
        eventId: '5',
        title: 'Market',
        occurrences: [
          DeviceCalendarOccurrence(start: DateTime(2026, 5, 1, 9)),
          DeviceCalendarOccurrence(
            start: DateTime(2026, 5, 2, 9),
            end: DateTime(2026, 5, 2, 12),
          ),
        ],
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, 2);
      expect(backend.createArgs.length, 2);
      expect(backend.createArgs.first['eventDescription'], 'EventID:5');
      await tester.pump();
      expect(find.text('calendar_event_added'), findsOneWidget);
    });

    testWidgets('counts only successful occurrences', (tester) async {
      backend.createSucceeds = false;
      final context = await pumpHost(tester);
      final future = addEventsToDeviceCalendar(
        context: context,
        eventId: '5',
        title: 'Market',
        occurrences: [DeviceCalendarOccurrence(start: DateTime(2026, 5, 1, 9))],
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, 0);
      await tester.pump();
      expect(find.text('error'), findsOneWidget);
    });

    testWidgets('skips the whole batch when already present', (tester) async {
      backend.events = [
        {'eventDescription': 'EventID:5', 'eventId': 'old'},
      ];
      final context = await pumpHost(tester);
      final future = addEventsToDeviceCalendar(
        context: context,
        eventId: '5',
        title: 'Market',
        occurrences: [
          DeviceCalendarOccurrence(start: DateTime(2026, 5, 1, 9)),
          DeviceCalendarOccurrence(start: DateTime(2026, 5, 8, 9)),
        ],
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, 0);
      expect(backend.createArgs, isEmpty);
    });
  });

  group('isListingInDeviceCalendar', () {
    testWidgets('false without permission', (tester) async {
      backend.hasPermission = false;
      expect(await isListingInDeviceCalendar(eventId: '1'), isFalse);
    });

    testWidgets('false when not present', (tester) async {
      final future = isListingInDeviceCalendar(eventId: '1');
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isFalse);
    });

    testWidgets('true when found', (tester) async {
      backend.events = [
        {'eventDescription': 'EventID:1', 'eventId': 'e'},
      ];
      final future = isListingInDeviceCalendar(eventId: '1');
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, isTrue);
    });
  });

  group('removeListingFromDeviceCalendar', () {
    testWidgets('returns 0 when permission is refused', (tester) async {
      backend.hasPermission = false;
      backend.grantOnRequest = false;
      final context = await pumpHost(tester);
      final count = await removeListingFromDeviceCalendar(
        context: context,
        eventId: '1',
      );
      expect(count, 0);
      await tester.pump();
      expect(find.text('calendar_permission_required'), findsOneWidget);
    });

    testWidgets('deletes matching events', (tester) async {
      backend.events = [
        {'eventDescription': 'EventID:1', 'eventId': 'a'},
        {'eventDescription': 'EventID:1', 'eventId': 'b'},
        {'description': 'other', 'eventId': 'c'},
      ];
      final context = await pumpHost(tester);
      final future = removeListingFromDeviceCalendar(
        context: context,
        eventId: '1',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, 2);
      expect(backend.calls.where((c) => c.method == 'deleteEvent').length, 2);
      await tester.pump();
      expect(find.text('calendar_events_removed'), findsOneWidget);
    });

    testWidgets('warns when nothing matched', (tester) async {
      final context = await pumpHost(tester);
      final future = removeListingFromDeviceCalendar(
        context: context,
        eventId: '1',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(await future, 0);
      await tester.pump();
      expect(find.text('calendar_no_events_found'), findsOneWidget);
    });
  });
}
