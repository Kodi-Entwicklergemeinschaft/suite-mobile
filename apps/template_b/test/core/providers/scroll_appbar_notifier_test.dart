import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/providers/scroll_appbar_notifier.dart';

import '../../helpers/provider_container.dart';

void main() {
  final providerA = NotifierProvider<ScrollAppBarNotifier, bool>(
    ScrollAppBarNotifier.new,
  );
  final providerB = NotifierProvider<ScrollAppBarNotifier, bool>(
    ScrollAppBarNotifier.new,
  );

  test('starts as not scrolled', () {
    expect(makeContainer().read(providerA), isFalse);
  });

  test('update changes state and ignores redundant updates', () {
    final c = makeContainer();
    final emitted = <bool>[];
    c.listen(providerA, (_, n) => emitted.add(n));

    c.read(providerA.notifier).update(true);
    c.read(providerA.notifier).update(true);
    c.read(providerA.notifier).update(false);

    expect(emitted, [true, false]);
  });

  test('state is isolated per provider declaration', () {
    final c = makeContainer();
    c.read(providerA.notifier).update(true);
    expect(c.read(providerA), isTrue);
    expect(c.read(providerB), isFalse);
  });
}
