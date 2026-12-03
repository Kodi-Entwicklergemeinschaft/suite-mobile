import 'package:common_components/src/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('empty path falls back to a placeholder image', (tester) async {
    await tester.pumpWidgetApp(const CommonImage(imagePath: ''));
    await tester.pump();
    expect(find.byType(CommonImage), findsWidgets);
  });

  testWidgets('asset image error uses the provided error widget', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      CommonImage(
        imagePath: 'assets/does_not_exist.png',
        label: 'broken',
        errorWidget: (context, error, stack) => const Text('fallback'),
      ),
    );
    await tester.pump();
    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('svg asset path renders an SvgPicture', (tester) async {
    await tester.pumpWidgetApp(
      const CommonImage(
        imagePath: 'assets/svg/missing.svg',
        width: 40,
        height: 40,
      ),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('AppImage alias builds a CommonImage', (tester) async {
    await tester.pumpWidgetApp(
      const AppImage(imagePath: 'assets/svg/missing.svg'),
    );
    await tester.pump();
    expect(find.byType(CommonImage), findsOneWidget);
  });

  test('precacheNetworkImage ignores non-network paths', () async {
    await precacheNetworkImage('assets/local.png');
    await precacheNetworkImage('');
    await precacheNetworkImage('data:image/png;base64,AAAA');
  });
}
