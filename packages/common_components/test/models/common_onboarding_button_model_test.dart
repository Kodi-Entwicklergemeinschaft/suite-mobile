import 'package:common_components/src/onboarding/data/models/onboarding_button_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CommonOnboardingButtonModel', () {
    test('fromJson', () {
      final m = CommonOnboardingButtonModel().fromJson({
        'label': 'Next',
        'behavior': 'next',
      });
      expect(m.label, 'Next');
      expect(m.behavior, 'next');
    });

    test('fromJson with missing', () {
      final m = CommonOnboardingButtonModel().fromJson({});
      expect(m.label, '');
      expect(m.behavior, '');
    });

    test('toJson', () {
      final m = CommonOnboardingButtonModel(label: 'Skip', behavior: 'skip');
      final json = m.toJson();
      expect(json['label'], 'Skip');
      expect(json['behavior'], 'skip');
    });
  });
}
