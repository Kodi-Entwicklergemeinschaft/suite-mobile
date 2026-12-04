import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/ui/widgets/partners_widget.dart';

import '../../../../helpers/profile_l10n.dart';

void main() {
  testWidgets('renders nothing with no items', (tester) async {
    await tester.pumpAppL10n(PartnersWidget(config: PartnersConfig(items: [])));
    expect(find.byType(ClipRRect), findsNothing);
  });

  testWidgets('renders title and one image per item', (tester) async {
    await tester.pumpAppL10n(
      PartnersWidget(
        config: PartnersConfig(
          label: 'Our partners',
          items: [
            PartnerItem(label: 'A'),
            PartnerItem(label: 'B'),
            PartnerItem(label: 'C'),
          ],
        ),
      ),
    );
    expect(find.text('Our partners'), findsOneWidget);
    expect(find.byType(ClipRRect), findsNWidgets(3));
  });

  testWidgets(
    'no title when label missing; tapping item without action is safe',
    (tester) async {
      await tester.pumpAppL10n(
        PartnersWidget(
          config: PartnersConfig(items: [PartnerItem(label: 'A')]),
        ),
      );
      expect(find.byType(Text), findsNothing);
      await tester.tap(find.byType(ClipRRect));
      await tester.pump();
    },
  );
}
