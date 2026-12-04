import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filter_selection_state.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filters_provider.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';
import 'package:template_b/feat/listing_filters/presentation/screens/listing_filters_screen.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

class _FakeHome extends HomeNotifier {
  @override
  HomeState build() => HomeState();
  void bump() => state = state.copyWith(
    localityToggleVersion: state.localityToggleVersion + 1,
  );
}

const _groups = [
  ListingFilterGroupModel(
    type: 'multiselect',
    key: 'g',
    label: 'Group',
    options: [ListingFilterOptionModel(key: 'a', label: 'Opt A')],
  ),
];

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerListingUiFallbacks();
  });

  late MockListingRepo repo;
  setUp(() {
    repo = MockListingRepo();
    stubGetListings(
      repo,
      (_) => Right(listingPage([ListingModel(id: '1', title: 'One')])),
    );
  });

  Future<ListingFiltersScreenParams> openFilters(
    WidgetTester tester, {
    List<dynamic> extra = const [],
    String? slug = 'news',
    bool isBottomBar = false,
  }) async {
    final log = NamedRouteLog();
    await tester.pumpNamedScreen(
      ListingScreen(
        params: ListingScreenParams(
          categorySlug: slug ?? '',
          isBottomBar: isBottomBar,
        ),
      ),
      overrides: [
        listingRepoOverride(repo),
        listingPageFiltersProviderFamily.overrideWith((ref, q) => _groups),
        ...extra.cast(),
      ],
      namedRoutes: {'listing_filters': '/listing_filters'},
      log: log,
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pump();
    await tester.pump();
    return log.extras['listing_filters'] as ListingFiltersScreenParams;
  }

  List<ListingFilterModel> requests() => verify(
    () => repo.getListings(captureAny()),
  ).captured.cast<ListingFilterModel>();

  testWidgets('filters sheet receives groups and the empty initial selection', (
    tester,
  ) async {
    final p = await openFilters(tester);
    expect(p.filterGroups.single.key, 'g');
    expect(p.initialSelected.isEmpty, isTrue);
  });

  testWidgets('applying generic selections requests groupFilters', (
    tester,
  ) async {
    final p = await openFilters(tester);
    clearInteractions(repo);
    p.onApply(
      const ListingFilterSelectionState(
        genericSelections: {
          'g': {'a'},
          'empty': <String>{},
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    final f = requests().last;
    expect(f.groupFilters, {
      'g': ['a'],
    });
    expect(f.extraQueryParams, anyOf(isNull, isEmpty));
    expect(f.eventStartFrom, isNull);
  });

  testWidgets('groups resolved via queryParams skip groupFilters', (
    tester,
  ) async {
    final p = await openFilters(tester);
    clearInteractions(repo);
    p.onApply(
      const ListingFilterSelectionState(
        genericSelections: {
          'mine': {'mine'},
        },
        extraQueryParamsByGroup: {
          'mine': {'mine': 'true'},
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    final f = requests().last;
    expect(f.groupFilters, anyOf(isNull, isEmpty));
    expect(f.extraQueryParams, {'mine': 'true'});
  });

  testWidgets('time preset resolves to an event date range', (tester) async {
    final p = await openFilters(tester);
    clearInteractions(repo);
    p.onApply(const ListingFilterSelectionState(timeFilterKey: 'today'));
    await tester.pump();
    await tester.pump();
    final f = requests().last;
    expect(f.eventStartFrom, isNotNull);
    expect(f.eventStartTo, isNotNull);
  });

  testWidgets('custom from/to dates take precedence', (tester) async {
    final p = await openFilters(tester);
    clearInteractions(repo);
    final from = DateTime(2026, 3, 1);
    final to = DateTime(2026, 3, 9);
    p.onApply(
      ListingFilterSelectionState(
        timeFilterKey: 'today',
        customFromDate: from,
        customToDate: to,
      ),
    );
    await tester.pump();
    await tester.pump();
    final f = requests().last;
    expect(f.eventStartFrom, from);
    expect(f.eventStartTo, to);
  });

  testWidgets('applied selection is passed back as initial selection', (
    tester,
  ) async {
    final log = NamedRouteLog();
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [
        listingRepoOverride(repo),
        listingPageFiltersProviderFamily.overrideWith((ref, q) => _groups),
      ],
      namedRoutes: {'listing_filters': '/listing_filters'},
      log: log,
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pump();
    final first = log.extras['listing_filters'] as ListingFiltersScreenParams;
    first.onApply(
      const ListingFilterSelectionState(
        genericSelections: {
          'g': {'a'},
        },
      ),
    );
    await tester.pump();
    // go back to the listing screen then reopen
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pump();
    final second = log.extras['listing_filters'] as ListingFiltersScreenParams;
    expect(second.initialSelected.genericSelections['g'], {'a'});
  });

  testWidgets('bottom-bar screens use their own family key', (tester) async {
    final p = await openFilters(tester, isBottomBar: true);
    expect(p.filterGroups, isNotEmpty);
    expect(requests().any((f) => f.categorySlug == 'news'), isTrue);
  });

  testWidgets('locality toggle version bump refreshes the listing', (
    tester,
  ) async {
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [
        listingRepoOverride(repo),
        homeProvider.overrideWith(() => _FakeHome()),
        listingPageFiltersProviderFamily.overrideWith((ref, q) => const []),
      ],
    );
    await tester.pump();
    await tester.pump();
    clearInteractions(repo);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(ListingScreen)),
    );
    (c.read(homeProvider.notifier) as _FakeHome).bump();
    await tester.pump();
    await tester.pump();
    verify(() => repo.getListings(any())).called(1);
  });
}
