import 'app_colors.dart';
import 'app_assets.dart';
import 'app_font.dart';
import 'client_settings.dart';
import 'footer_text.dart';

class AppTheme {
  final AppColors colors;
  final AppAssets? assets;
  final AppFont font;
  final String? title;
  final String? description;
  final ClientSettings clientSettings;
  final bool onboardingEnabled;
  final bool enableAddListing;

  final bool enableAuth;

  /// Whether the "Change Language" option is shown. Defaults to false so
  /// it stays hidden for tenants whose theme config doesn't enable it.
  final bool enableLanguageChange;

  /// Master switch for every search bar in the app, from the theme API's
  /// `is_global_search_visible`. Defaults to true so tenants whose theme
  /// doesn't send the key keep their search bars.
  final bool isGlobalSearchVisible;

  /// Footer card config; disabled when the theme API sends none.
  final FooterText footerText;

  const AppTheme({
    required this.colors,
    this.assets,
    required this.font,
    this.title,
    this.description,
    this.clientSettings = ClientSettings.defaultSettings,
    this.onboardingEnabled = false,
    this.enableAddListing = false,
    this.enableAuth = true,
    this.enableLanguageChange = false,
    this.isGlobalSearchVisible = true,
    this.footerText = const FooterText(),
  });

  factory AppTheme.fromJson(Map<String, dynamic> json) {
    return AppTheme(
      colors: AppColors.fromJson(json['colors'] as Map<String, dynamic>? ?? {}),
      assets: AppAssets.fromJson(json['assets'] as Map<String, dynamic>? ?? {}),
      font: AppFont.fromJson(json['font'] as Map<String, dynamic>? ?? {}),
      title: json['title'] as String?,
      description: json['description'] as String?,
      clientSettings: ClientSettings.fromJson(
        json['clientSettings'] as Map<String, dynamic>? ?? {},
      ),
      onboardingEnabled: json['onboardingEnabled'] as bool? ?? false,
      enableAddListing: json['enableAddListing'] as bool? ?? false,
      enableAuth: json['enableAuth'] as bool? ?? true,
      enableLanguageChange: json['enableLanguageChange'] as bool? ?? false,
      isGlobalSearchVisible: json['is_global_search_visible'] as bool? ?? true,
      footerText: FooterText.fromJson(
        json['footerText'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'colors': colors.toJson(),
      'assets': assets?.toJson(),
      'font': font.toJson(),
      'title': title,
      'description': description,
      'clientSettings': clientSettings.toJson(),
      'onboardingEnabled': onboardingEnabled,
      'enableAddListing': enableAddListing,
      'enableAuth': enableAuth,
      'enableLanguageChange': enableLanguageChange,
      'is_global_search_visible': isGlobalSearchVisible,
      'footerText': footerText.toJson(),
    };
  }

  static const defaultTheme = AppTheme(
    colors: AppColors.defaultColors,
    font: AppFont.defaultFont,
  );
}
