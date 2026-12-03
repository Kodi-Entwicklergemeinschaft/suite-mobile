/// The city/languages and language-preference APIs send country codes
/// instead of ISO 639-1 language codes for Danish and Swedish ('dk' instead
/// of 'da', 'se' instead of 'sv'). Our translations are registered under
/// the ISO codes, so an unmapped 'dk' would silently fall back to the
/// default language.
const _countryToLanguageCode = {'dk': 'da', 'se': 'sv'};

/// Maps a backend-supplied language code to the ISO code the app's
/// translations use. Codes that are already valid pass through unchanged.
String normalizeLanguageCode(String code) {
  final lower = code.toLowerCase();
  return _countryToLanguageCode[lower] ?? lower;
}
