import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

enum PermissionResult { granted, deniedForever, denied, serviceDisabled }

class PermissionHelper {
  static Future<PermissionResult> requestLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return PermissionResult.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return PermissionResult.deniedForever;
    }
    if (permission == LocationPermission.denied) {
      return PermissionResult.denied;
    }
    return PermissionResult.granted;
  }

  static Future<Position> getCurrentPosition() {
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  static Future<bool> openSettings() => openAppSettings();
}
