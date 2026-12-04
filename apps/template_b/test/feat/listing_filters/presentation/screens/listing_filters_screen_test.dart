import 'package:common_components/common_components.dart'
    show AppButton, CommonCalendar;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filter_selection_state.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';
import 'package:template_b/feat/listing_filters/presentation/screens/listing_filters_screen.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

const _groups = [
  ListingFilterGroupModel(
    type: 'time',
    key: 'time',
    label: 'When',
    options: [
      ListingFilterOptionModel(key: 'today', label: 'Today'),
      ListingFilterOptionModel(key: 'this_week', label: 'This week'),
      ListingFilterOptionModel(key: 'custom_date', label: 'Custom Date'),
    ],
  ),
  ListingFilterGroupModel(
    type: 'timeperiod',
    key: 'period',
    label: 'Period',
    options: [
      ListingFilterOptionModel(key: 'eventStartFrom', label: 'From Date'),
      ListingFilterOptionModel(key: 'eventStartTo', label: 'To Date'),
    ],
  ),
  ListingFilterGroupModel(
    type: 'multiselect',
    key: 'loc',
    label: 'Where',
    options: [
      ListingFilterOptionModel(key: '-', label: 'All'),
      ListingFilterOptionModel(key: 'a', label: 'Alpha'),
      ListingFilterOptionModel(key: 'b', label: 'Beta'),
    ],
  ),
  ListingFilterGroupModel(
    type: 'singleselect',
    key: 'mine',
    label: 'Owner',
    options: [
      ListingFilterOptionModel(
        key: 'mine',
        label: 'My Events',
        queryParams: {'mine': 'true'},
        requireLogin: true,
      ),
      ListingFilterOptionModel(key: 'all', label: 'Everyone'),
      ListingFilterOptionModel(key: null, label: 'skipped'),
    ],
  ),
  ListingFilterGroupModel(type: 'multiselect', key: 'empty', label: 'Empty'),
];

void main() {
  setUpAll(initScreenHarness);

  ListingFilterSelectionState? applied;
  var applyCount = 0;

  Future<GoRouter> open(
    WidgetTester tester, {
    ListingFilterSelectionState initial = const ListingFilterSelectionState(),
    bool loggedIn = true,
    List<ListingFilterGroupModel> groups = _groups,
    Size surface = const Size(375, 812),
  }) async {
    applied = null;
    applyCount = 0;
    final router = await tester.pumpNamedScreen(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => context.push('/filters'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      surfaceSize: surface,
      overrides: [authOverride(loggedIn)],
      extraRoutes: [
        GoRoute(
          path: '/filters',
          builder: (_, _) => ListingFiltersScreen(
            params: ListingFiltersScreenParams(
              filterGroups: groups,
              initialSelected: initial,
              onApply: (s) {
                applied = s;
                applyCount++;
              },
            ),
          ),
        ),
        GoRoute(
          name: 'sign_in',
          path: '/signin',
          builder: (_, _) => const RouteStub('/signin'),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return router;
  }

  // The calendar dialog's buttons render outside the 375px test surface, so
  // drive its confirm/cancel callbacks directly.
  CommonCalendar calendar(WidgetTester tester) =>
      tester.widget<CommonCalendar>(find.byType(CommonCalendar));

  Finder applyButton() => find.text('applyFilters');

  testWidgets('renders groups, hides empty ones, apply disabled initially', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('filter'), findsOneWidget);
    for (final t in [
      'When',
      'Today',
      'Period',
      'From Date',
      'To Date',
      'Where',
      'Alpha',
      'Owner',
      'My Events',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Empty'), findsNothing);
    expect(find.text('skipped'), findsNothing);
    // apply is disabled: tapping does nothing
    await tester.tap(applyButton());
    await tester.pump();
    expect(applyCount, 0);
    expect(find.byType(ListingFiltersScreen), findsOneWidget);
  });

  testWidgets('selecting a time preset then apply returns it and pops', (
    tester,
  ) async {
    final router = await open(tester);
    await tester.tap(find.text('Today'));
    await tester.pump();
    await tester.tap(applyButton());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(applied?.timeFilterKey, 'today');
    expect(router.currentLocation, '/');
    expect(find.byType(ListingFiltersScreen), findsNothing);
  });

  testWidgets('tapping a selected time preset deselects it', (tester) async {
    await open(tester);
    await tester.tap(find.text('Today'));
    await tester.pump();
    await tester.tap(find.text('This week'));
    await tester.pump();
    await tester.tap(find.text('This week'));
    await tester.pump();
    await tester.tap(applyButton()); // disabled now
    await tester.pump();
    expect(applyCount, 0);
  });

  testWidgets('multiselect: All selects everything, deselect clears All', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('Alpha')); // deselect one -> All off
    await tester.pump();
    await tester.tap(applyButton());
    await tester.pump();
    await tester.pump();
    expect(applied!.genericSelections['loc'], {'b'});
  });

  testWidgets('singleselect with requireLogin: guest is prompted', (
    tester,
  ) async {
    await open(tester, loggedIn: false);
    await tester.tap(find.text('My Events'));
    await tester.pump();
    await tester.pump();
    expect(find.text('please_login_to_continue'), findsOneWidget);
    // dialog sign in navigates to sign in route
    await tester.tap(find.text('cancel'));
    await tester.pump();
    await tester.pump();
    await tester.tap(applyButton()); // still disabled
    await tester.pump();
    expect(applyCount, 0);
  });

  testWidgets('guest dialog Sign in button pushes sign-in route', (
    tester,
  ) async {
    final router = await open(tester, loggedIn: false);
    await tester.tap(find.text('My Events'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('sign_in').last);
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/signin');
  });

  testWidgets('singleselect: logged in selects, stores query params', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('My Events'));
    await tester.pump();
    await tester.tap(find.text('Everyone')); // replaces selection
    await tester.pump();
    await tester.tap(applyButton());
    await tester.pump();
    await tester.pump();
    expect(applied!.genericSelections['mine'], {'all'});
    expect(applied!.extraQueryParamsByGroup['mine'], isEmpty);
  });

  testWidgets('singleselect keeps option queryParams', (tester) async {
    await open(tester);
    await tester.tap(find.text('My Events'));
    await tester.pump();
    await tester.tap(applyButton());
    await tester.pump();
    await tester.pump();
    expect(applied!.extraQueryParamsByGroup['mine'], {'mine': 'true'});
  });

  testWidgets('From/To date pickers: To needs From first', (tester) async {
    await open(tester);
    await tester.tap(find.text('To Date'));
    await tester.pump();
    await tester.pump();
    expect(find.text('select_from_date_first'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('From Date'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CommonCalendar), findsOneWidget);
    calendar(tester).onConfirm!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    expect(find.text(today), findsOneWidget);
    expect(find.text('From Date'), findsNothing);

    await tester.tap(find.text('To Date'));
    await tester.pump();
    await tester.pump();
    calendar(tester).onConfirm!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(today), findsNWidgets(2));
    // A leftover snack bar overlay can sit on the Apply button; invoke the
    // button callback directly.
    final btn = tester.widget<AppButton>(find.byType(AppButton));
    expect(btn.disabled, isFalse);
    btn.onPressed!();
    await tester.pump();
    await tester.pump();
    expect(applied!.customFromDate, isNotNull);
    expect(applied!.customToDate, isNotNull);
  });

  testWidgets('cancelling the calendar leaves the selection untouched', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('From Date'));
    await tester.pump();
    await tester.pump();
    calendar(tester).onCancel!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('From Date'), findsOneWidget);
  });

  testWidgets('custom date option: pick shows date, re-tap deselects', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Custom Date'));
    await tester.pump();
    await tester.pump();
    calendar(tester).onConfirm!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    expect(find.text(today), findsOneWidget);
    expect(find.text('Custom Date'), findsNothing);
    await tester.tap(find.text(today));
    await tester.pump();
    await tester.pump();
    expect(find.text('Custom Date'), findsOneWidget);
  });

  testWidgets('custom date calendar can be cancelled', (tester) async {
    await open(tester);
    await tester.tap(find.text('Custom Date'));
    await tester.pump();
    await tester.pump();
    calendar(tester).onCancel!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Custom Date'), findsOneWidget);
  });

  testWidgets('reset commits an empty selection immediately', (tester) async {
    await open(
      tester,
      initial: const ListingFilterSelectionState(
        genericSelections: {
          'loc': {'a'},
        },
      ),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(applyCount, 1);
    expect(applied!.isEmpty, isTrue);
    // after reset nothing is selected: apply disabled, refresh disabled
    await tester.tap(applyButton());
    await tester.pump();
    expect(applyCount, 1);
  });

  testWidgets('back button pops without applying', (tester) async {
    final router = await open(tester);
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(applyCount, 0);
    expect(router.currentLocation, '/');
  });

  testWidgets('scrolling toggles the app bar tint', (tester) async {
    final many = [
      ListingFilterGroupModel(
        type: 'multiselect',
        key: 'big',
        label: 'Big',
        options: [
          for (var i = 0; i < 80; i++)
            ListingFilterOptionModel(key: 'k$i', label: 'Option number $i'),
        ],
      ),
    ];
    await open(tester, groups: many);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pump();
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.backgroundColor, isNot(Colors.transparent));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 600));
    await tester.pump();
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      Colors.transparent,
    );
  });

  test('ListingFiltersScreenParams keeps its fields', () {
    final p = ListingFiltersScreenParams(
      filterGroups: const [],
      initialSelected: const ListingFilterSelectionState(),
      onApply: (_) {},
    );
    expect(p.filterGroups, isEmpty);
    expect(p.initialSelected.isEmpty, isTrue);
  });
}
