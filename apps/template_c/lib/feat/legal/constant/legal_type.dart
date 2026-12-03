enum LegalType {
  termsOfUse('terms-of-use'),
  imprint('imprint'),
  privacyPolicy('privacy-policy'),
  accessibility('accessibility');

  final String name;
  const LegalType(this.name);
}
