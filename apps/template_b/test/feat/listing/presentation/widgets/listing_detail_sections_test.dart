import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing/controllers/locality_name_lookup_provider.dart';
import 'package:template_b/feat/listing/data/models/listing_creator_model.dart';
import 'package:template_b/feat/listing/data/models/listing_locality_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_upcoming_date_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/created_by_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/event_info_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_city_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/recurring_dates_widget.dart';

import '../../../../helpers/profile_l10n.dart';

void main() {
  group('EventInfoWidget', () {
    testWidgets('renders nothing without event info', (tester) async {
      await tester.pumpAppL10n(EventInfoWidget(listing: ListingModel(id: '1')));
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('shows address row', (tester) async {
      await tester.pumpAppL10n(
        EventInfoWidget(listing: ListingModel(address: 'Main Street 1')),
      );
      expect(find.text('Main Street 1'), findsOneWidget);
      expect(find.byIcon(Icons.location_on), findsOneWidget);
      expect(find.byIcon(Icons.event), findsNothing);
    });

    testWidgets('shows start and end rows when set', (tester) async {
      await tester.pumpAppL10n(
        EventInfoWidget(
          listing: ListingModel(
            eventStart: '2026-05-01T10:00:00Z',
            eventEnd: '2026-05-01T12:00:00Z',
          ),
        ),
      );
      expect(find.byIcon(Icons.event), findsOneWidget);
      expect(find.byIcon(Icons.event_available), findsOneWidget);
      expect(find.byIcon(Icons.location_on), findsNothing);
    });

    testWidgets('empty strings count as no info', (tester) async {
      await tester.pumpAppL10n(
        EventInfoWidget(
          listing: ListingModel(address: '', eventStart: ''),
        ),
      );
      expect(find.byType(Icon), findsNothing);
    });
  });

  group('RecurringDatesWidget', () {
    ListingModel listing(int n, {bool recurring = true}) => ListingModel(
      isRecurring: recurring,
      upcomingDates: [
        for (var i = 0; i < n; i++)
          ListingUpcomingDateModel(
            startDate:
                '2026-06-${(i + 1).toString().padLeft(2, '0')}T10:00:00Z',
          ),
      ],
    );

    testWidgets('hidden when not recurring or empty', (tester) async {
      await tester.pumpAppL10n(
        RecurringDatesWidget(listing: listing(2, recurring: false)),
      );
      expect(find.byIcon(Icons.calendar_today), findsNothing);
      await tester.pumpAppL10n(RecurringDatesWidget(listing: listing(0)));
      expect(find.byIcon(Icons.calendar_today), findsNothing);
    });

    testWidgets('shows up to 3 and toggles show more/less', (tester) async {
      await tester.pumpAppL10n(RecurringDatesWidget(listing: listing(5)));
      expect(find.byIcon(Icons.calendar_today), findsNWidgets(3));
      final toggle = find.byType(GestureDetector).last;
      await tester.tap(toggle);
      await tester.pump();
      expect(find.byIcon(Icons.calendar_today), findsNWidgets(5));
      await tester.tap(find.byType(GestureDetector).last);
      await tester.pump();
      expect(find.byIcon(Icons.calendar_today), findsNWidgets(3));
    });

    testWidgets('no toggle for 3 or fewer', (tester) async {
      await tester.pumpAppL10n(RecurringDatesWidget(listing: listing(3)));
      expect(find.byIcon(Icons.calendar_today), findsNWidgets(3));
      expect(find.byType(GestureDetector), findsNothing);
    });
  });

  group('CreatedByWidget', () {
    testWidgets('hidden without a name', (tester) async {
      await tester.pumpAppL10n(CreatedByWidget(creator: ListingCreatorModel()));
      expect(find.byIcon(Icons.person), findsNothing);
    });

    testWidgets(
      'shows name, person icon without avatar, chevron when tappable',
      (tester) async {
        var taps = 0;
        await tester.pumpAppL10n(
          CreatedByWidget(
            creator: ListingCreatorModel(displayName: 'Jane'),
            onTap: () => taps++,
          ),
        );
        expect(find.text('Jane'), findsOneWidget);
        expect(find.byIcon(Icons.person), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right), findsOneWidget);
        await tester.tap(find.text('Jane'));
        expect(taps, 1);
      },
    );

    testWidgets('no chevron without onTap; falls back to username', (
      tester,
    ) async {
      await tester.pumpAppL10n(
        CreatedByWidget(creator: ListingCreatorModel(username: 'jane_u')),
      );
      expect(find.text('jane_u'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });
  });

  group('ListingCityWidget', () {
    final lookup = {'a': 'Musterdorf', 'b': 'Musterstadt'};

    testWidgets('hidden with no active localities', (tester) async {
      await tester.pumpAppL10n(
        const ListingCityWidget(localities: []),
        overrides: [
          localityNameLookupProvider.overrideWith((_) async => lookup),
        ],
      );
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('single city', (tester) async {
      await tester.pumpAppL10n(
        ListingCityWidget(
          localities: [ListingLocalityModel(localityId: 'a', isActive: true)],
        ),
        overrides: [
          localityNameLookupProvider.overrideWith((_) async => lookup),
        ],
      );
      await tester.pump();
      expect(find.textContaining('Musterdorf'), findsOneWidget);
      expect(find.textContaining('Musterstadt'), findsNothing);
    });

    testWidgets('multiple cities skip inactive and unknown ids', (
      tester,
    ) async {
      await tester.pumpAppL10n(
        ListingCityWidget(
          localities: [
            ListingLocalityModel(localityId: 'a', isActive: true),
            ListingLocalityModel(localityId: 'b'),
            ListingLocalityModel(localityId: 'c', isActive: true),
            ListingLocalityModel(localityId: 'a', isActive: true),
            ListingLocalityModel(localityId: 'b', isActive: false),
          ],
        ),
        overrides: [
          localityNameLookupProvider.overrideWith((_) async => lookup),
        ],
      );
      await tester.pump();
      expect(find.textContaining('Musterdorf, Musterstadt'), findsOneWidget);
    });

    testWidgets('nothing while loading or on error', (tester) async {
      await tester.pumpAppL10n(
        ListingCityWidget(localities: [ListingLocalityModel(localityId: 'a')]),
        overrides: [
          localityNameLookupProvider.overrideWith(
            (_) async => throw Exception('x'),
          ),
        ],
      );
      await tester.pump();
      expect(find.byType(Text), findsNothing);
    });
  });
}
