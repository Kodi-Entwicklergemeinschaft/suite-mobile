import 'package:common_components/src/widgets/common_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/translation_registry.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    TranslationRegistry.instance.registerTranslations('en', const {
      'calendar_month_jan': 'Jan',
      'calendar_month_feb': 'Feb',
      'calendar_month_mar': 'Mar',
      'calendar_month_apr': 'Apr',
      'calendar_month_may': 'May',
      'calendar_month_jun': 'Jun',
      'calendar_month_jul': 'Jul',
      'calendar_month_aug': 'Aug',
      'calendar_month_sep': 'Sep',
      'calendar_month_oct': 'Oct',
      'calendar_month_nov': 'Nov',
      'calendar_month_dec': 'Dec',
      'calendar_weekday_mo': 'Mo',
      'calendar_weekday_tu': 'Tu',
      'calendar_weekday_we': 'We',
      'calendar_weekday_th': 'Th',
      'calendar_weekday_fr': 'Fr',
      'calendar_weekday_sa': 'Sa',
      'calendar_weekday_su': 'Su',
      'calendar_cancel': 'Cancel',
      'calendar_confirm_range': 'Select',
      'select': 'select',
      'has_events_label': 'has events',
      'previous_label': 'previous',
      'next_label': 'next',
    });
    await initWidgetHarness();
  });

  final june15 = DateTime(2025, 6, 15);

  Widget host({
    DateTime? initialDate,
    DateTime? initialRangeStart,
    DateTime? initialRangeEnd,
    List<DateTime> highlightedDates = const [],
    Map<DateTime, List<Color>>? events,
    void Function(DateTime)? onDateSelected,
    void Function(DateTime, DateTime?)? onRangeChanged,
    CalendarSelectionMode mode = CalendarSelectionMode.single,
    bool showButtons = true,
    bool isLineGrid = false,
    DateTime? minSelectableDate,
    VoidCallback? onCancel,
    VoidCallback? onConfirm,
    Color? selectedDayColor,
  }) {
    return Scaffold(
      body: SingleChildScrollView(
        child: CommonCalendar(
          initialDate: initialDate,
          initialRangeStart: initialRangeStart,
          initialRangeEnd: initialRangeEnd,
          highlightedDates: highlightedDates,
          events: events,
          onDateSelected: onDateSelected,
          onRangeChanged: onRangeChanged,
          selectionMode: mode,
          showButtons: showButtons,
          isLineGrid: isLineGrid,
          minSelectableDate: minSelectableDate,
          onCancel: onCancel,
          onConfirm: onConfirm,
          selectedDayColor: selectedDayColor,
        ),
      ),
    );
  }

  testWidgets('renders the month header, weekdays and buttons', (tester) async {
    await tester.pumpWidgetApp(host(initialDate: june15));
    expect(find.text('Jun 2025'), findsOneWidget);
    expect(find.text('Mo'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
  });

  testWidgets('single mode selects a day and fires callbacks', (tester) async {
    DateTime? selected;
    var cancels = 0;
    var confirms = 0;
    await tester.pumpWidgetApp(
      host(
        initialDate: june15,
        onDateSelected: (date) => selected = date,
        onCancel: () => cancels++,
        onConfirm: () => confirms++,
      ),
    );
    await tester.tap(find.text('20'));
    await tester.pump();
    expect(selected, DateTime(2025, 6, 20));
    await tester.tap(find.text('Cancel'));
    await tester.tap(find.text('Select'));
    expect(cancels, 1);
    expect(confirms, 1);
  });

  testWidgets('hides buttons when showButtons is false', (tester) async {
    await tester.pumpWidgetApp(host(initialDate: june15, showButtons: false));
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Select'), findsNothing);
  });

  testWidgets('range mode builds and reorders the range', (tester) async {
    final changes = <List<DateTime?>>[];
    await tester.pumpWidgetApp(
      host(
        mode: CalendarSelectionMode.range,
        initialRangeStart: june15,
        onRangeChanged: (start, end) => changes.add([start, end]),
      ),
    );
    await tester.tap(find.text('20'));
    await tester.pump();
    expect(changes.last, [june15, DateTime(2025, 6, 20)]);
    await tester.tap(find.text('25'));
    await tester.pump();
    expect(changes.last, [DateTime(2025, 6, 25), null]);
    await tester.tap(find.text('10'));
    await tester.pump();
    expect(changes.last, [DateTime(2025, 6, 10), DateTime(2025, 6, 25)]);
    await tester.tap(find.text('24'));
    await tester.pump();
    expect(changes.last, [DateTime(2025, 6, 24), null]);
  });

  testWidgets('disabled days before the minimum do nothing', (tester) async {
    var selections = 0;
    await tester.pumpWidgetApp(
      host(
        initialDate: june15,
        minSelectableDate: june15,
        onDateSelected: (_) => selections++,
      ),
    );
    await tester.tap(find.text('10'));
    await tester.pump();
    expect(selections, 0);
    await tester.tap(find.text('20'));
    await tester.pump();
    expect(selections, 1);
  });

  testWidgets('navigates between months with the arrows', (tester) async {
    await tester.pumpWidgetApp(host(initialDate: june15));
    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pump();
    expect(find.text('Jul 2025'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.chevron_left).first);
    await tester.pump();
    expect(find.text('May 2025'), findsOneWidget);
  });

  testWidgets('month/year picker changes the displayed month', (tester) async {
    await tester.pumpWidgetApp(host(initialDate: june15));
    await tester.tap(find.text('Jun 2025'));
    await tester.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    await tester.tap(find.text('Dec'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026'), findsOneWidget);
  });

  testWidgets('renders the line grid separator', (tester) async {
    await tester.pumpWidgetApp(host(initialDate: june15, isLineGrid: true));
    expect(find.byType(Divider), findsWidgets);
  });

  testWidgets('renders event and highlight dots', (tester) async {
    await tester.pumpWidgetApp(
      host(
        initialDate: june15,
        highlightedDates: [DateTime(2025, 6, 18)],
        events: {
          DateTime(2025, 6, 19): [Colors.red, Colors.blue],
        },
      ),
    );
    expect(find.text('18'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
  });

  testWidgets('selectedDayColor is applied to the selected cell', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      host(initialDate: june15, selectedDayColor: Colors.orange),
    );
    final containers = tester.widgetList<Container>(
      find.descendant(
        of: find.byType(CommonCalendar),
        matching: find.byType(Container),
      ),
    );
    expect(
      containers.any(
        (c) => (c.decoration as BoxDecoration?)?.color == Colors.orange,
      ),
      isTrue,
    );
  });

  group('show', () {
    testWidgets('returns the picked day in single mode', (tester) async {
      DateTime? result;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await CommonCalendar.show<DateTime>(
                  context,
                  initialDate: june15,
                  selectionMode: CalendarSelectionMode.single,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(result, DateTime(2025, 6, 20));
    });

    testWidgets('returns a range in range mode', (tester) async {
      DateTimeRange? result;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await CommonCalendar.show<DateTimeRange>(
                  context,
                  initialRangeStart: june15,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(result, DateTimeRange(start: june15, end: DateTime(2025, 6, 20)));
    });

    testWidgets('confirm without a range returns null', (tester) async {
      DateTimeRange? result;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await CommonCalendar.show<DateTimeRange>(context);
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });

    testWidgets('cancel returns null', (tester) async {
      DateTimeRange? result;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await CommonCalendar.show<DateTimeRange>(
                  context,
                  initialRangeStart: june15,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });
  });
}
