import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Default test font (Ahem): every glyph is exactly fontSize wide, so a
/// 10px font gives 10px per character and line breaks are predictable.
Future<String> _render(
  WidgetTester tester,
  String text, {
  required double width,
  required bool onlyOverlongWords,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(
          width: width,
          child: HyphenatedText(
            text,
            maxLines: 3,
            onlyOverlongWords: onlyOverlongWords,
            style: const TextStyle(fontSize: 10),
          ),
        ),
      ),
    ),
  );
  final rich = tester.widget<RichText>(find.byType(RichText).first);
  return rich.text.toPlainText();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initHyphenation(DefaultResourceLoaderLanguage.de1996);
  });

  testWidgets('onlyOverlongWords moves a fitting word to the next line whole', (
    tester,
  ) async {
    final text = await _render(
      tester,
      'Freizeit & Tourismus',
      width: 150,
      onlyOverlongWords: true,
    );
    expect(text, 'Freizeit &\nTourismus');
  });

  testWidgets('onlyOverlongWords breaks Amtliche Mitteilungen between words', (
    tester,
  ) async {
    final text = await _render(
      tester,
      'Amtliche Mitteilungen',
      width: 150,
      onlyOverlongWords: true,
    );
    expect(text, 'Amtliche\nMitteilungen');
  });

  testWidgets('default mode splits a fitting word at the line end', (
    tester,
  ) async {
    final text = await _render(
      tester,
      'Freizeit & Tourismus',
      width: 150,
      onlyOverlongWords: false,
    );
    expect(text, contains('‐\n'));
  });

  testWidgets('onlyOverlongWords still hyphenates a word wider than a line', (
    tester,
  ) async {
    final text = await _render(
      tester,
      'Abfallwirtschaft',
      width: 100,
      onlyOverlongWords: true,
    );
    expect(text, contains('‐\n'));
    expect(text.replaceAll('‐\n', ''), 'Abfallwirtschaft');
  });
}
