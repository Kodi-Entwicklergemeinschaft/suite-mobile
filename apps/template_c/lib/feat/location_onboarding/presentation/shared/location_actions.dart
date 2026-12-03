import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:locale/locale.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/common_enums.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/utils/permission_helper.dart';
import 'package:template_c/feat/location_onboarding/controller/location_onboarding_controller.dart';
import 'package:template_c/feat/location_onboarding/data/model/response_model/location_response_model.dart';

/// Location logic shared by the intro-journey location screen and the
/// regular location selection screen. Only the UI differs between the two.

/// Text shown in the search field when the screen opens.
String initialLocationText(AppPreferenceManager preferences) {
  final fullAddress = preferences.getStringOrNull(
    StorageKeys.selectedLocationFullAddress,
  );
  return (fullAddress != null && fullAddress.isNotEmpty)
      ? fullAddress
      : preferences.getStringOrEmpty(StorageKeys.selectedLocation);
}

/// Name shown in the map marker; null for guests.
String? mapMarkerUserName(AppPreferenceManager preferences) {
  if (preferences.getStringOrEmpty(StorageKeys.authRole) ==
      UserRole.guest.value) {
    return null;
  }
  final userName = preferences.getStringOrEmpty(StorageKeys.userName);
  return userName.isNotEmpty ? userName : null;
}

double initialRadiusKm(AppPreferenceManager preferences) {
  final radius = preferences.getDouble(StorageKeys.radius);
  return radius > 0 ? radius : 4;
}

LatLng selectedLatLngOrDefault(
  LocationItemModel? selected,
  AppPreferenceManager preferences,
) {
  final lat = double.tryParse(
    selected?.lat ?? preferences.getDouble(StorageKeys.lat).toString(),
  );
  final lon = double.tryParse(
    selected?.lon ?? preferences.getDouble(StorageKeys.long).toString(),
  );
  if (lat != null && lon != null) return LatLng(lat, lon);
  return LatLng(49.7913, 9.9534);
}

/// Forwards search-field changes to the controller, clearing the current
/// selection once the text no longer matches it.
void onLocationQueryChanged(WidgetRef ref, String query) {
  final notifier = ref.read(locationOnboardingControllerProvider.notifier);
  final selected = ref
      .read(locationOnboardingControllerProvider)
      .selectedLocation;
  final selectedLabel = selected == null
      ? null
      : (selected.displayName ?? selected.name ?? '');
  if (selectedLabel != null &&
      selectedLabel.isNotEmpty &&
      query.trim() != selectedLabel) {
    notifier.selectLocation(null);
  }
  notifier.searchLocations(query);
}

Future<void> useCurrentLocation(BuildContext context, WidgetRef ref) async {
  final result = await ref
      .read(locationOnboardingControllerProvider.notifier)
      .useCurrentLocation();

  if (!context.mounted) return;

  switch (result) {
    case PermissionResult.granted:
      final locationState = ref.read(locationOnboardingControllerProvider);
      if (locationState.errorMessage != null) {
        AppSnackBar.showError(context, locationState.errorMessage!);
      }
      break;
    case PermissionResult.denied:
      AppSnackBar.showError(context, 'location_permission_denied'.tr);
      break;
    case PermissionResult.deniedForever:
      await PermissionHelper.openSettings();
      break;
    case PermissionResult.serviceDisabled:
      AppSnackBar.showError(context, 'location_service_disabled'.tr);
      break;
  }
}

/// Persists the selected location + radius. Returns true on success.
Future<bool> saveLocationPreference(
  WidgetRef ref,
  AppPreferenceManager preferences,
) {
  return ref
      .read(locationOnboardingControllerProvider.notifier)
      .updateLocationPreference(
        initialLocalityName: preferences.getStringOrEmpty(
          StorageKeys.selectedLocation,
        ),
        initialLat: preferences.getDouble(StorageKeys.lat),
        initialLon: preferences.getDouble(StorageKeys.long),
      );
}
