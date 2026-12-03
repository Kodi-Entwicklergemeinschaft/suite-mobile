class LocationRequestModel {
  String name;

  LocationRequestModel({required this.name});
}

class ReverseGeocodeRequestModel {
  double latitude;
  double longitude;

  ReverseGeocodeRequestModel({required this.latitude, required this.longitude});
}
