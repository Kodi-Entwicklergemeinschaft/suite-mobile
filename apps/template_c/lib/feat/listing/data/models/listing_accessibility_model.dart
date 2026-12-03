/// One entry of the listing's top-level `accessibility` array, e.g.
/// `{type: wheelchair_accessible, name: Barrier-free access, value: true,
/// icon: .../check.svg}` or `{type: language, name: Language,
/// value: German, icon: .../globe.svg}`.
///
/// `value` is either a bool (feature available / not available) or a
/// string (e.g. the event language). The backend picks the matching icon.
class ListingAccessibilityModel {
  final String? type;
  final String? name;
  final Object? value;
  final String? icon;

  const ListingAccessibilityModel({
    this.type,
    this.name,
    this.value,
    this.icon,
  });

  factory ListingAccessibilityModel.fromJson(Map<String, dynamic> json) {
    final raw = json['value'];
    return ListingAccessibilityModel(
      type: json['type'] as String?,
      name: json['name'] as String?,
      value: raw is bool || raw is String ? raw : raw?.toString(),
      icon: json['icon'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'value': value,
    'icon': icon,
  };

  /// Non-null for yes/no features; null for text-valued entries (language).
  bool? get isAvailable => value is bool ? value as bool : null;

  /// Text shown on the chip: the feature name for yes/no entries, the value
  /// itself (e.g. "German") for text-valued entries.
  String get displayLabel {
    final v = value;
    if (v is String && v.trim().isNotEmpty) return v.trim();
    return name?.trim() ?? '';
  }

  bool get hasLabel => displayLabel.isNotEmpty;
}
