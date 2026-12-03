typedef LocationResponseModel = List<LocationItemModel>;

LocationResponseModel locationResponseModelFromJsonList(dynamic json) {
  if (json is List) {
    return json
        .whereType<Map<String, dynamic>>()
        .map(LocationItemModel.fromJson)
        .toList();
  }
  return <LocationItemModel>[];
}

LocationItemModel? locationItemModelFromReverseJson(dynamic json) {
  if (json is Map<String, dynamic> && json['error'] == null) {
    return LocationItemModel.fromJson(json);
  }
  return null;
}

class LocationAddress {
  final String? suburb;
  final String? cityDistrict;
  final String? city;
  final String? town;
  final String? village;
  final String? county;
  final String? postcode;

  LocationAddress({
    this.suburb,
    this.cityDistrict,
    this.city,
    this.town,
    this.village,
    this.county,
    this.postcode,
  });

  factory LocationAddress.fromJson(Map<String, dynamic> json) {
    return LocationAddress(
      suburb: json['suburb'],
      cityDistrict: json['city_district'],
      city: json['city'],
      town: json['town'],
      village: json['village'],
      county: json['county'],
      postcode: json['postcode'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'suburb': suburb,
      'city_district': cityDistrict,
      'city': city,
      'town': town,
      'village': village,
      'county': county,
      'postcode': postcode,
    };
  }
}

class LocationItemModel {
  final int? placeId;
  final String? licence;
  final String? osmType;
  final int? osmId;
  final String? lat;
  final String? lon;
  final String? className;
  final String? type;
  final int? placeRank;
  final double? importance;
  final String? addresstype;
  final String? name;
  final String? displayName;
  final List<String>? boundingbox;
  final LocationAddress? address;

  LocationItemModel({
    this.placeId,
    this.licence,
    this.osmType,
    this.osmId,
    this.lat,
    this.lon,
    this.className,
    this.type,
    this.placeRank,
    this.importance,
    this.addresstype,
    this.name,
    this.displayName,
    this.boundingbox,
    this.address,
  });

  /// The district or city name suitable for display, e.g. as the header
  /// locality label. Prefers a named district/suburb (like "Old Town" or
  /// "Riverside") over the city, and always avoids street names or house
  /// numbers, unlike [displayName] which lists the most specific match first.
  String? get shortLocalityName {
    final addr = address;
    if (addr == null) return name;
    return addr.suburb ??
        addr.cityDistrict ??
        addr.city ??
        addr.town ??
        addr.village ??
        name;
  }

  factory LocationItemModel.fromJson(Map<String, dynamic> json) {
    return LocationItemModel(
      placeId: json['place_id'],
      licence: json['licence'],
      osmType: json['osm_type'],
      osmId: json['osm_id'],
      lat: json['lat'],
      lon: json['lon'],
      className: json['class'],
      type: json['type'],
      placeRank: json['place_rank'],
      importance: json['importance']?.toDouble(),
      addresstype: json['addresstype'],
      name: json['name'],
      displayName: json['display_name'],
      boundingbox: json['boundingbox'] != null
          ? List<String>.from(json['boundingbox'])
          : null,
      address: json['address'] is Map<String, dynamic>
          ? LocationAddress.fromJson(json['address'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'place_id': placeId,
      'licence': licence,
      'osm_type': osmType,
      'osm_id': osmId,
      'lat': lat,
      'lon': lon,
      'class': className,
      'type': type,
      'place_rank': placeRank,
      'importance': importance,
      'addresstype': addresstype,
      'name': name,
      'display_name': displayName,
      'boundingbox': boundingbox,
      'address': address?.toJson(),
    };
  }
}
