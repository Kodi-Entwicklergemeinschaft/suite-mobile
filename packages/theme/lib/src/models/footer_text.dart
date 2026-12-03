/// Theme API `footerText` — whether the app shows its footer card, and the
/// card's image.
class FooterText {
  final bool enabled;
  final String? image;

  const FooterText({this.enabled = false, this.image});

  factory FooterText.fromJson(Map<String, dynamic> json) {
    return FooterText(
      enabled: json['enabled'] as bool? ?? false,
      image: json['image'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {'enabled': enabled, 'image': image};
}
