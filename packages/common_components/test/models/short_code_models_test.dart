import 'package:common_components/src/short_code/model/request/short_code_request_model.dart';
import 'package:common_components/src/short_code/model/response/short_code_response_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShortCode models', () {
    test('ShortCodeRequestModel round trip', () {
      final json = {
        'deviceInfo': {'userAgent': 'ua', 'platform': 'ios'},
        'metadata': {'purpose': 'auth', 'appVersion': '1.0'},
        'ttlSeconds': 300,
      };
      final m = ShortCodeRequestModel().fromJson(json);
      expect(m.deviceInfo?.userAgent, 'ua');
      expect(m.metadata?.purpose, 'auth');
      expect(m.ttlSeconds, 300);
      final out = m.toJson();
      expect(out['ttlSeconds'], 300);
    });

    test('ShortCodeResponseModel round trip', () {
      final json = {
        'success': true,
        'data': {
          'ottToken': 'tok',
          'portalUrl': 'url',
          'expiresAt': '2025-01-01',
        },
        'message': 'ok',
        'timestamp': 't',
        'path': 'p',
        'statusCode': 200,
      };
      final m = ShortCodeResponseModel().fromJson(json);
      expect(m.success, true);
      expect(m.data?.ottToken, 'tok');
      final out = m.toJson();
      expect(out['statusCode'], 200);
    });
  });
}
