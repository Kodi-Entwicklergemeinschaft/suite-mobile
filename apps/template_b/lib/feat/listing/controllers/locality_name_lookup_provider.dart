import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/home/service/home_service.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';

/// Resolves `localityId -> name`, independent of the home tab's own
/// paginated/on-demand locality state (which isn't guaranteed to be loaded,
/// or to contain every locality, by the time a listing detail screen needs
/// to display a listing's city/cities).
final localityNameLookupProvider = FutureProvider<Map<String, String>>((
  ref,
) async {
  final service = ref.watch(homeServiceProvider);
  final result = await service.getLocalities(
    GetLocalitiesFilterModel(isActive: true, limit: 100),
  );

  return result.fold(
    (_) => <String, String>{},
    (response) => {
      for (final item in response.items)
        if (item.name?.isNotEmpty == true) item.id: item.name!,
    },
  );
});

/// Resolves the display name of the user's currently selected locality, for
/// actions (e.g. Digital Townhall's single-locality shortcut) that resolve
/// straight to a `linkhub` action without carrying a locality name of their
/// own. Only returns a name when exactly one locality is selected — with
/// zero or several selected there's no single unambiguous name to show.
final selectedLocalityNameProvider = FutureProvider<String?>((ref) async {
  final service = ref.watch(homeServiceProvider);
  final result = await service.getLocalities(
    GetLocalitiesFilterModel(isActive: true, limit: 100),
  );

  return result.fold((_) => null, (response) {
    final selected = response.items.where((item) => item.isSelected).toList();
    if (selected.length != 1) return null;
    final name = selected.first.name;
    return name?.isNotEmpty == true ? name : null;
  });
});
