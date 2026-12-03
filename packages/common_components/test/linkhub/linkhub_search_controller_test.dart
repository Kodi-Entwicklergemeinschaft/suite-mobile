import 'package:common_components/src/linkhub/linkhub_search_controller.dart';
import 'package:common_components/src/linkhub/linkhub_group_model.dart';
import 'package:common_components/src/linkhub/linkhub_link_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LinkhubSearchNotifier', () {
    final key = Object();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(linkhubSearchProvider(key).notifier);
    notifier.seed(
      [LinkhubLinkModel(title: 'Hello', url: 'u', action: 'url_browser')],
      [
        LinkhubGroupModel(
          title: 'G',
          links: [
            LinkhubLinkModel(title: 'World', url: 'u', action: 'url_browser'),
          ],
        ),
      ],
    );
    notifier.search('hello');
    expect(container.read(linkhubSearchProvider(key)).filteredLinks.length, 1);
    notifier.search('world');
    expect(container.read(linkhubSearchProvider(key)).filteredGroups.length, 1);
    notifier.search('');
    expect(container.read(linkhubSearchProvider(key)).hasActiveSearch, false);
  });
}
