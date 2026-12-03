import 'package:common_components/src/favorites/favorite_overrides_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FavoriteOverridesNotifier', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(favoriteOverridesProvider.notifier);
    expect(container.read(favoriteOverridesProvider), <String, bool>{});
    notifier.set('id1', true);
    expect(container.read(favoriteOverridesProvider)['id1'], true);
    final map = container.read(favoriteOverridesProvider);
    expect(map.isFavorite('id1', false), true);
    expect(map.isFavorite('missing', false), false);
  });
}
