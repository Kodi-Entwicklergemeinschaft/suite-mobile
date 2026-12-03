import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

class MapWithRadiusParams {
  double height;
  double width;
  LatLng selectedLatLong;
  double initialRadiusKm;
  void Function(double radiusKm)? onRadiusChanged;
  String? userName;

  /// Optional widget pinned to the top-right corner of the map.
  Widget? topRightAction;

  /// Corner radius of the map; 0 for an edge-to-edge map.
  double? borderRadius;

  /// Space around the radius card (left/right/bottom). Defaults to 6.
  EdgeInsets? radiusCardMargin;

  /// Inner padding of the radius card.
  EdgeInsets? radiusCardPadding;

  /// Space between the "perimeter" row and the slider track.
  double? radiusCardSpacing;

  MapWithRadiusParams({
    required this.height,
    required this.width,
    required this.selectedLatLong,
    this.initialRadiusKm = 4.0,
    this.onRadiusChanged,
    this.userName,
    this.topRightAction,
    this.borderRadius,
    this.radiusCardMargin,
    this.radiusCardPadding,
    this.radiusCardSpacing,
  });
}
