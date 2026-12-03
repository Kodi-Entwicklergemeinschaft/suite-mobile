import 'package:flutter/widgets.dart';

/// Params for the regular "select location" screen (landing page, profile,
/// search filter). The intro journey uses `LocationOnboardingParams`.
class LocationSelectionParams {
  /// Called after the location was saved. Ignored when [isSearchFilter].
  final void Function(BuildContext context)? onConfirm;

  /// When true, nothing is saved; the screen pops with
  /// `(lat, lon, radiusKm, name)` for the search location filter.
  final bool isSearchFilter;

  const LocationSelectionParams({this.onConfirm, this.isSearchFilter = false});
}
