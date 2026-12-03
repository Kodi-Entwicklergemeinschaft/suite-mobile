import 'package:common_components/src/constants/common_api_endpoints.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CommonApiEndpoints', () {
    expect(CommonApiEndpoints.imageUpload, isA<String>());
    expect(CommonApiEndpoints.shortCodeConfig, isA<String>());
  });
}
