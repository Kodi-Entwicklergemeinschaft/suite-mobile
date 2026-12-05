import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/linkhub_service/data/model/linkhub_service_model.dart';
import 'package:template_b/feat/linkhub_service/presentation/linkhub_screen.dart';

import '../../helpers/small_features_fakes.dart';

void main() {
  const links = [
    LinkhubLinkModel(
      title: 'City site',
      url: 'https://c.de',
      action: 'url_browser',
    ),
    LinkhubLinkModel(
      title: 'Forms',
      url: 'https://f.de',
      action: 'url_webview',
    ),
  ];

  testWidgets('forwards model fields to CommonLinkhubScreen', (tester) async {
    await tester.pumpL10n(
      const LinkhubScreen(
        service: LinkhubServiceModel(
          id: '1',
          title: 'Hub title',
          variant: 'accordion',
          groups: [],
          links: links,
          localityName: 'Musterstadt',
        ),
      ),
    );
    await tester.pump();
    final screen = tester.widget<CommonLinkhubScreen>(
      find.byType(CommonLinkhubScreen),
    );
    expect(screen.title, 'Hub title');
    expect(screen.isAccordion, isTrue);
    expect(screen.links, links);
    expect(screen.localityName, 'Musterstadt');
    expect(screen.imageUrl, isNull);
  });

  testWidgets('list variant is not accordion', (tester) async {
    await tester.pumpL10n(
      const LinkhubScreen(
        service: LinkhubServiceModel(
          id: '1',
          title: 'Hub',
          variant: 'list',
          groups: [],
          links: links,
        ),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<CommonLinkhubScreen>(find.byType(CommonLinkhubScreen))
          .isAccordion,
      isFalse,
    );
  });
}
