class FeatureSetting {
  final bool enable;
  final Map<String, dynamic> config;

  const FeatureSetting({this.enable = false, this.config = const {}});

  factory FeatureSetting.fromJson(Map<String, dynamic> json) {
    return FeatureSetting(
      enable: json['enable'] as bool? ?? false,
      config: json['config'] as Map<String, dynamic>? ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {'enable': enable, 'config': config};
  }

  static const disabled = FeatureSetting();
}

class ClientSettings {
  final FeatureSetting favourites;

  const ClientSettings({this.favourites = FeatureSetting.disabled});

  factory ClientSettings.fromJson(Map<String, dynamic> json) {
    return ClientSettings(
      favourites: FeatureSetting.fromJson(
        json['favourites'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {'favourites': favourites.toJson()};
  }

  static const defaultSettings = ClientSettings();
}
