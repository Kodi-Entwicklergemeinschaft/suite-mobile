import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/services/controller/locality_filter_draft_controller.dart';
import 'package:template_b/feat/services/presentation/screens/locality_filter_screen.dart';

import '../../helpers/small_features_fakes.dart';

List<LocalityItem> items(int n) => [
  for (var i = 1; i <= n; i++) LocalityItem(id: 'id$i', name: 'Town $i'),
];

void main() {
  late FakeHomeNotifier home;

  Future<void> pump(
    WidgetTester tester, {
    Set<String> selected = const {},
    int count = 5,
  }) async {
    home = FakeHomeNotifier(
      HomeState(
        filterLocalityItems: items(count),
        selectedLocalityIds: selected,
      ),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/filter'),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: '/filter',
          builder: (_, _) => const LocalityFilterScreen(),
        ),
      ],
    );
    await tester.pumpL10nRouter(
      router,
      overrides: <Override>[homeProvider.overrideWith(() => home)],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Set<String> draft(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(LocalityFilterScreen)),
  ).read(localityFilterDraftProvider);

  testWidgets('loads all localities on open and renders a chip per item', (
    tester,
  ) async {
    await pump(tester);
    expect(home.loadFilterCalls, 1);
    expect(find.byType(FilterChipWidget), findsNWidgets(5));
    expect(find.text('Town 1'), findsOneWidget);
    expect(find.text('filter_by_locality'), findsOneWidget);
    expect(find.text('applyFilters'), findsOneWidget);
  });

  testWidgets('draft is seeded from the home selection', (tester) async {
    await pump(tester, selected: {'id2'});
    expect(draft(tester), {'id2'});
    final chip = tester.widget<FilterChipWidget>(
      find.widgetWithText(FilterChipWidget, 'Town 2'),
    );
    expect(chip.isSelected, isTrue);
  });

  testWidgets('tapping chips toggles selection without touching home', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Town 1'));
    await tester.pump();
    await tester.tap(find.text('Town 3'));
    await tester.pump();
    expect(draft(tester), {'id1', 'id3'});
    await tester.tap(find.text('Town 1'));
    await tester.pump();
    expect(draft(tester), {'id3'});
    expect(home.appliedLocalities, isNull);
  });

  testWidgets('exceeding the max shows an error snackbar and keeps draft', (
    tester,
  ) async {
    await pump(tester, count: 5);
    for (final n in [1, 2, 3, 4]) {
      await tester.tap(find.text('Town $n'));
      await tester.pump();
    }
    expect(draft(tester), {'id1', 'id2', 'id3'});
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('reset is disabled until something is selected, then clears', (
    tester,
  ) async {
    await pump(tester);
    IconButton resetButton() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.refresh),
        matching: find.byType(IconButton),
      ),
    );
    expect(resetButton().onPressed, isNull);
    await tester.tap(find.text('Town 1'));
    await tester.pump();
    expect(resetButton().onPressed, isNotNull);
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(draft(tester), isEmpty);
  });

  testWidgets('apply commits selected items to home and closes screen', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Town 2'));
    await tester.pump();
    await tester.tap(find.text('Town 4'));
    await tester.pump();
    await tester.tap(find.text('applyFilters'));
    await tester.pumpAndSettle();
    expect(home.appliedLocalities!.map((e) => e.id), ['id2', 'id4']);
    expect(find.byType(LocalityFilterScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('apply with nothing selected commits an empty list', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('applyFilters'));
    await tester.pumpAndSettle();
    expect(home.appliedLocalities, isEmpty);
  });

  testWidgets('back button pops without applying', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(LocalityFilterScreen), findsNothing);
    expect(home.appliedLocalities, isNull);
  });

  testWidgets('shows progress indicator while loading and list is empty', (
    tester,
  ) async {
    home = FakeHomeNotifier(HomeState(isLoadingFilterLocalities: true));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const LocalityFilterScreen()),
      ],
    );
    await tester.pumpL10nRouter(
      router,
      overrides: <Override>[homeProvider.overrideWith(() => home)],
    );
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    expect(find.byType(FilterChipWidget), findsNothing);
  });
}
