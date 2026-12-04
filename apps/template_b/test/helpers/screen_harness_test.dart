import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';

import 'screen_harness.dart';

class _Demo extends StatelessWidget {
  const _Demo();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text('hello'.tr),
        Image.network('https://example.com/a.png', width: 10, height: 10),
        ElevatedButton(
          onPressed: () => context.push('/next'),
          child: const Text('go'),
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(initScreenHarness);

  testWidgets('harness renders l10n, network image and navigates', (t) async {
    final router = await t.pumpScreen(const _Demo());
    expect(find.text('hello'), findsOneWidget);
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/next')), findsOneWidget);
    expect(router.currentLocation, '/next');
  });
}
