import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';

import '../../helpers/listing_fixtures.dart';
import '../../helpers/listing_ui_helpers.dart';
import '../../helpers/screen_harness.dart';

class _MockHandler extends Mock implements TemplateBHandler {}

class _Fb extends Fake implements BuildContext {}

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerFallbackValue(_Fb());
    registerFallbackValue(ListingModel().fromJson(fullListingJson()).action!);
  });

  /// Pumps a button that runs [onTap] with a live context + ref.
  Future<(GoRouter, NamedRouteLog)> pumpButton(
    WidgetTester tester,
    void Function(BuildContext, WidgetRef) onTap, {
    List<dynamic> overrides = const [],
  }) async {
    final log = NamedRouteLog();
    final router = await tester.pumpNamedScreen(
      Scaffold(
        body: Consumer(
          builder: (context, ref, _) => Center(
            child: ElevatedButton(
              onPressed: () => onTap(context, ref),
              child: const Text('go'),
            ),
          ),
        ),
      ),
      overrides: [...overrides.cast()],
      namedRoutes: {'listing_detail': '/d'},
      log: log,
    );
    return (router, log);
  }

  group('openListing', () {
    testWidgets('no action: pushes detail screen with the id', (tester) async {
      final (router, log) = await pumpButton(
        tester,
        (c, r) => openListing(c, r, ListingModel(id: 'x1')),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump();
      expect(router.currentLocation, '/d');
      expect(
        (log.extras['listing_detail'] as ListingDetailScreenParams).listingId,
        'x1',
      );
    });

    testWidgets('no action and no id: does nothing', (tester) async {
      final (router, _) = await pumpButton(tester, (c, r) {
        openListing(c, r, ListingModel());
        openListing(c, r, ListingModel(id: ''));
      });
      await tester.tap(find.text('go'));
      await tester.pump();
      expect(router.currentLocation, '/');
    });

    testWidgets('with action: dispatches through the handler', (tester) async {
      final handler = _MockHandler();
      when(
        () => handler.executeAction(
          any(),
          any(),
          title: any(named: 'title'),
          emitOpenEvent: any(named: 'emitOpenEvent'),
          navigationContext: any(named: 'navigationContext'),
        ),
      ).thenAnswer((_) async {});
      final listing = ListingModel().fromJson(fullListingJson(id: 'a9'));
      final (router, _) = await pumpButton(
        tester,
        (c, r) => openListing(c, r, listing),
        overrides: [templateBHandlerProvider.overrideWithValue(handler)],
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      final captured = verify(
        () => handler.executeAction(
          any(),
          any(),
          title: captureAny(named: 'title'),
          emitOpenEvent: any(named: 'emitOpenEvent'),
          navigationContext: captureAny(named: 'navigationContext'),
        ),
      ).captured;
      expect(captured[0], 'Title');
      expect(captured[1], {'listingId': 'a9'});
      expect(router.currentLocation, '/');
    });

    testWidgets('with action but no id: empty navigation context', (
      tester,
    ) async {
      final handler = _MockHandler();
      when(
        () => handler.executeAction(
          any(),
          any(),
          title: any(named: 'title'),
          emitOpenEvent: any(named: 'emitOpenEvent'),
          navigationContext: any(named: 'navigationContext'),
        ),
      ).thenAnswer((_) async {});
      final action = ListingModel().fromJson(fullListingJson()).action;
      await pumpButton(
        tester,
        (c, r) => openListing(c, r, ListingModel(action: action)),
        overrides: [templateBHandlerProvider.overrideWithValue(handler)],
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      final nav = verify(
        () => handler.executeAction(
          any(),
          any(),
          title: any(named: 'title'),
          emitOpenEvent: any(named: 'emitOpenEvent'),
          navigationContext: captureAny(named: 'navigationContext'),
        ),
      ).captured.single;
      expect(nav, isEmpty);
    });
  });

  group('shareListing', () {
    testWidgets('builds plain text with all parts and strips html', (
      tester,
    ) async {
      final share = mockSharePlus();
      await pumpButton(
        tester,
        (c, r) => shareListing(
          title: 'Fest',
          summary: '<p>Line1<br/>Line2 <b>bold</b></p>',
          url: ' http://x ',
          dateRange: '01.01.2026',
          address: ' Street 1 ',
          context: c,
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      final args = share.calls.single.arguments as Map;
      final text = args['text'] as String;
      expect(text, startsWith('checkThisListing: Fest'));
      expect(text, contains('Line1\nLine2 bold'));
      expect(text, contains('filterByDate: 01.01.2026'));
      expect(text, contains('address: Street 1'));
      expect(text, contains('otherInfo: http://x'));
      expect(text, isNot(contains('<')));
      // origin anchored to the calling widget (non-zero rect)
      expect(args['originWidth'] as double, greaterThan(0));
    });

    testWidgets('omits empty optional parts; works without context', (
      tester,
    ) async {
      final share = mockSharePlus();
      await pumpButton(
        tester,
        (c, r) => shareListing(title: 'Only', summary: '  ', url: ''),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      final text = (share.calls.single.arguments as Map)['text'] as String;
      expect(text, 'checkThisListing: Only');
    });
  });

  group('calendar helpers', () {
    ListingModel listing(Map<String, dynamic> patch) =>
        ListingModel().fromJson({...fullListingJson(id: 'cal1'), ...patch});

    Future<void> run(
      WidgetTester tester,
      Future<void> Function(BuildContext) fn,
    ) async {
      await pumpButton(tester, (c, r) => fn(c));
      await tester.tap(find.text('go'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets('single event is created in the writable calendar', (
      tester,
    ) async {
      final cal = mockDeviceCalendar(withCalendar: true);
      await run(
        tester,
        (c) => addListingToCalendar(
          c,
          listing({'isRecurring': false, 'eventEnd': null}),
        ),
      );
      expect(cal.methods, contains('createOrUpdateEvent'));
      final args =
          cal.calls
                  .firstWhere((x) => x.method == 'createOrUpdateEvent')
                  .arguments
              as Map;
      expect(args['calendarId'], 'c1');
      expect(args['eventTitle'], 'Title');
      expect(args['eventDescription'], contains('EventID:cal1'));
    });

    testWidgets('recurring listing creates one event per occurrence', (
      tester,
    ) async {
      final cal = mockDeviceCalendar(withCalendar: true);
      await run(
        tester,
        (c) => addListingToCalendar(
          c,
          listing({
            'isRecurring': true,
            'upcomingDates': [
              {
                'startDate': '2026-06-01T10:00:00Z',
                'endDate': '2026-06-01T11:00:00Z',
              },
              {'startDate': '2026-06-08T10:00:00Z'},
              {'startDate': 'garbage'},
              {'startDate': ''},
            ],
          }),
        ),
      );
      expect(cal.methods.where((m) => m == 'createOrUpdateEvent').length, 2);
    });

    testWidgets('recurring with only invalid dates does nothing', (
      tester,
    ) async {
      final cal = mockDeviceCalendar(withCalendar: true);
      await run(
        tester,
        (c) => addListingToCalendar(
          c,
          listing({
            'isRecurring': true,
            'upcomingDates': [
              {'startDate': 'garbage'},
            ],
          }),
        ),
      );
      expect(cal.calls, isEmpty);
    });

    testWidgets('no/invalid eventStart does nothing', (tester) async {
      final cal = mockDeviceCalendar(withCalendar: true);
      await run(tester, (c) async {
        await addListingToCalendar(c, ListingModel(id: 'a'));
        await addListingToCalendar(c, ListingModel(id: 'a', eventStart: ''));
        await addListingToCalendar(
          c,
          ListingModel(id: 'a', eventStart: 'not-a-date'),
        );
      });
      expect(cal.calls, isEmpty);
    });

    testWidgets('permission denied: no event is created', (tester) async {
      final cal = mockDeviceCalendar(permitted: false, withCalendar: true);
      await run(
        tester,
        (c) => addListingToCalendar(c, listing({'isRecurring': false})),
      );
      expect(cal.methods, contains('requestPermissions'));
      expect(cal.methods, isNot(contains('createOrUpdateEvent')));
    });

    testWidgets('isListingAddedToCalendar reflects events in calendar', (
      tester,
    ) async {
      mockDeviceCalendar(withCalendar: true, existingEventId: 'cal1');
      late bool found;
      late bool other;
      await run(tester, (c) async {
        found = await isListingAddedToCalendar(ListingModel(id: 'cal1'));
        other = await isListingAddedToCalendar(ListingModel(id: 'zzz'));
      });
      expect(found, isTrue);
      expect(other, isFalse);
    });

    testWidgets('isListingAddedToCalendar false without permission', (
      tester,
    ) async {
      mockDeviceCalendar(permitted: false);
      late bool r;
      await run(tester, (c) async {
        r = await isListingAddedToCalendar(ListingModel(id: 'cal1'));
      });
      expect(r, isFalse);
    });

    testWidgets('removeListingFromCalendar deletes matching events', (
      tester,
    ) async {
      final cal = mockDeviceCalendar(
        withCalendar: true,
        existingEventId: 'cal1',
      );
      await run(
        tester,
        (c) => removeListingFromCalendar(c, ListingModel(id: 'cal1')),
      );
      expect(cal.methods, contains('deleteEvent'));
    });
  });

  group('launchUrlUtil', () {
    test('never throws for tel, mailto and bare hosts', () async {
      await launchUrlUtil('tel:+123');
      await launchUrlUtil('mailto:a@b.c');
      await launchUrlUtil('example.com/path');
      await launchUrlUtil('https://example.com');
    });
  });
}
