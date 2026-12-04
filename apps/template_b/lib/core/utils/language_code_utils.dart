/// The city/languages and language-preference APIs send country codes
/// instead of ISO 639-1 language codes for Danish and Swedish ('dk' instead
/// of 'da', 'se' instead of 'sv'). Our translations are registered under the
/// ISO codes, so an unmapped 'dk' would silently fall back to English.
const _countryToLanguageCode = {'dk': 'da', 'se': 'sv'};

/// Maps a backend-supplied language code to the ISO code the app's
/// translations use. Codes that are already valid pass through unchanged.
String normalizeLanguageCode(String code) {
  final lower = code.toLowerCase();
  return _countryToLanguageCode[lower] ?? lower;
}

const _languageCodeToCountry = {'da': 'dk', 'sv': 'se'};

/// Maps an app (ISO 639-1) language code to what the preferences API expects.
/// Apply only at the API boundary; keep ISO codes everywhere inside the app.
String toBackendLanguageCode(String code) {
  final lower = code.toLowerCase();
  return _languageCodeToCountry[lower] ?? lower;
}
