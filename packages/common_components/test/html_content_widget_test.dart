import 'package:common_components/common_components.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

const _sample = '<b>Vieles aus Musterstadt an einem Ort </b><div><b><br></b></div>'
    '<div><b>Egal, ob Sie zu Hause sind </b></div>'
    '<div><b>oder zu Besuch, </b></div>'
    '<div><b>dein </b><b>Musterstadt-Feeling </b></div>'
    '<div><b>beginnt </b><b>genau hier.</b></div>';

Future<String> _render(
  WidgetTester t,
  String html,
  bool preserve, {
  ThemeData? theme,
}) async {
  await t.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(600, 800),
      builder: (_, __) => MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SizedBox(
            width: 600,
            child: HtmlContentWidget(
              htmlContent: html,
              enableExpand: false,
              preserveCmsFormatting: preserve,
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  final texts = t
      .widgetList<RichText>(find.byType(RichText))
      .map((r) => r.text.toPlainText())
      .join('|');
  return '$texts h=${t.getSize(find.byType(Html)).height}';
}

/// (text, effective style, isLink) for every text run the widget paints.
Future<List<(String, TextStyle, bool)>> _runs(
  WidgetTester t,
  String html, {
  ThemeData? theme,
}) async {
  await _render(t, html, true, theme: theme);
  final runs = <(String, TextStyle, bool)>[];
  void walk(InlineSpan s, TextStyle inherited) {
    if (s is! TextSpan) return;
    final st = inherited.merge(s.style);
    if (s.text != null && s.text!.isNotEmpty) {
      runs.add((s.text!, st, s.recognizer is TapGestureRecognizer));
    }
    for (final c in s.children ?? const <InlineSpan>[]) {
      walk(c, st);
    }
  }

  for (final rt in t.widgetList<RichText>(find.byType(RichText))) {
    walk(rt.text, const TextStyle());
  }
  return runs;
}

void main() {
  testWidgets('keeps spaces between split inline tags and one line per div', (
    t,
  ) async {
    final out = (await _render(t, _sample, true)).replaceAll('\u00a0', ' ');
    expect(out, contains('dein Musterstadt-Feeling'));
    expect(out, contains('beginnt genau hier.'));
    expect(out, isNot(contains('deinMusterstadt')));
    expect(out, isNot(contains('beginntgenau')));
  });

  testWidgets('each Enter is exactly one line, blank lines included', (
    t,
  ) async {
    double h(String s) =>
        double.parse(RegExp(r'h=([\d.]+)').firstMatch(s)!.group(1)!);
    final one = h(await _render(t, '<div>A</div>', true));
    final two = h(await _render(t, '<div>A</div><div>B</div>', true));
    final blank1 = h(
      await _render(t, '<div>A</div><div><b><br></b></div><div>B</div>', true),
    );
    final blank2 = h(
      await _render(
        t,
        '<div>A</div><div><b><br></b></div><div><b><br></b></div><div>B</div>',
        true,
      ),
    );
    final line = two - one;
    expect(blank1 - two, closeTo(line, 3));
    expect(blank2 - blank1, closeTo(line, 3));
  });

  testWidgets('bare first line followed by a blank line keeps the blank line', (
    t,
  ) async {
    double h(String s) =>
        double.parse(RegExp(r'h=([\d.]+)').firstMatch(s)!.group(1)!);
    final noBlank = h(await _render(t, '<b>A</b><div><b>B</b></div>', true));
    final blank = h(
      await _render(
        t,
        '<b>A</b><div><b><br></b></div><div><b>B</b></div>',
        true,
      ),
    );
    final twoDivs = h(
      await _render(t, '<div><b>A</b></div><div><b>B</b></div>', true),
    );
    final threeDivsBlank = h(
      await _render(
        t,
        '<div><b>A</b></div><div><b><br></b></div><div><b>B</b></div>',
        true,
      ),
    );
    expect(noBlank, closeTo(twoDivs, 3));
    expect(blank, closeTo(threeDivsBlank, 3));
  });

  testWidgets('a phrase split across underlined tags stays one underline', (
    t,
  ) async {
    final runs = await _runs(t, '<div><u>one </u><u>two</u></div>');
    final underlined = runs
        .where((r) => r.$2.decoration == TextDecoration.underline)
        .map((r) => r.$1)
        .join();
    expect(underlined, 'one two');
  });

  testWidgets('bold/italic/underline keep their style inside a link', (
    t,
  ) async {
    for (final tag in ['b', 'i', 'u']) {
      final runs = await _runs(
        t,
        '<div><a href="https://e.com"><$tag>x</$tag></a></div>',
      );
      final link = runs.singleWhere((r) => r.$3).$2;
      expect(
        switch (tag) {
          'b' => link.fontWeight == FontWeight.bold,
          'i' => link.fontStyle == FontStyle.italic,
          _ => link.decoration == TextDecoration.underline,
        },
        isTrue,
        reason: tag,
      );
    }
  });

  testWidgets('inline colour is kept unless unreadable on the theme', (
    t,
  ) async {
    const html = '<div><span style="color: rgb(255, 0, 0);">red</span>'
        '<span style="color: #ff8800">orange</span>'
        '<span style="color: rgb(0, 0, 0);">black</span>'
        '<span style="color: #ffffff">white</span>'
        '<span style="color: notacolor">junk</span></div>';
    Color? colorOf(List<(String, TextStyle, bool)> runs, String text) =>
        runs.firstWhere((r) => r.$1 == text).$2.color;

    final light = await _runs(t, html, theme: ThemeData.light());
    expect(colorOf(light, 'red'), const Color(0xFFFF0000));
    expect(colorOf(light, 'orange'), const Color(0xFFFF8800));
    expect(colorOf(light, 'black'), const Color(0xFF000000));
    // White on a white background: dropped, theme colour used.
    expect(colorOf(light, 'white'), isNot(const Color(0xFFFFFFFF)));
    expect(colorOf(light, 'junk'), isNot(const Color(0x00000000)));

    final dark = await _runs(t, html, theme: ThemeData.dark());
    expect(colorOf(dark, 'red'), const Color(0xFFFF0000));
    expect(colorOf(dark, 'white'), const Color(0xFFFFFFFF));
    // Black on the dark background: dropped.
    expect(colorOf(dark, 'black'), isNot(const Color(0xFF000000)));
  });
}
