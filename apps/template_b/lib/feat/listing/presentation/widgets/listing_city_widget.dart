import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../data/models/listing_locality_model.dart';
import '../../controllers/locality_name_lookup_provider.dart';

/// Shows "City: X" or "Cities: X, Y" for a listing, resolved from its
/// `localities` (id-only) against the locality name lookup.
class ListingCityWidget extends ConsumerWidget {
  final List<ListingLocalityModel>? localities;

  const ListingCityWidget({super.key, this.localities});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = (localities ?? const [])
        .where((l) => l.isActive != false && l.localityId?.isNotEmpty == true)
        .map((l) => l.localityId!)
        .toSet()
        .toList();
    if (ids.isEmpty) return const SizedBox.shrink();

    final lookupAsync = ref.watch(localityNameLookupProvider);
    return lookupAsync.when(
      data: (namesById) {
        final names = ids
            .map((id) => namesById[id])
            .whereType<String>()
            .toList();
        if (names.isEmpty) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final label = names.length == 1 ? 'city'.tr : 'cities'.tr;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CommonText(
            titleText: '$label: ${names.join(', ')}',
            textStyle: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
