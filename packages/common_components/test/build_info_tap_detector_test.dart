import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  group('environmentForBaseUrl', () {
    test('maps each backend gateway host to its environment', () {
      expect(
        environmentForBaseUrl('https://dev-api.example.com'),
        'development',
      );
      expect(
        environmentForBaseUrl('https://staging-api.example.com'),
        'staging',
      );
      expect(environmentForBaseUrl('https://uat-api.example.com'), 'uat');
      expect(environmentForBaseUrl('https://api.example.com'), 'production');
    });

    test('ignores path, trailing slash, case and surrounding spaces', () {
      expect(
        environmentForBaseUrl('https://staging-api.example.com/api/v1/'),
        'staging',
      );
      expect(environmentForBaseUrl('HTTPS://UAT-API.Example.com'), 'uat');
      expect(
        environmentForBaseUrl('  https://api.example.com  '),
        'production',
      );
    });

    test('does not match env names inside the path or another host', () {
      // The path contains "dev"; the host is production.
      expect(
        environmentForBaseUrl('https://api.example.com/v1/devices'),
        'production',
      );
      // "evaluation" contains "uat"; "devexample" contains "dev".
      expect(
        environmentForBaseUrl('https://evaluation.example.de'),
        'unknown (evaluation.example.de)',
      );
      expect(
        environmentForBaseUrl('https://staging-api.devexample.de'),
        'unknown (staging-api.devexample.de)',
      );
    });

    test('returns unknown for a missing, empty or host-less value', () {
      expect(environmentForBaseUrl(null), 'unknown');
      expect(environmentForBaseUrl(''), 'unknown');
      expect(environmentForBaseUrl('   '), 'unknown');
      expect(environmentForBaseUrl('not a url'), 'unknown');
    });
  });

  group('BuildInfoTapDetector', () {
    setUp(() {
      dotenv.loadFromString(
        envString: 'BASE_URL=https://dev-api.example.com',
      );
      PackageInfo.setMockInitialValues(
        appName: 'app',
        packageName: 'de.example.app',
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
    });

    Future<void> pumpDetector(WidgetTester tester) {
      return tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: BuildInfoTapDetector(child: Text('tap me'))),
          ),
        ),
      );
    }

    Future<void> tapTimes(WidgetTester tester, int times) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.text('tap me'));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('opens the dialog only on the 10th consecutive tap', (
      tester,
    ) async {
      await pumpDetector(tester);

      await tapTimes(tester, 9);
      await tester.pumpAndSettle();
      expect(find.text('Build info'), findsNothing);

      await tapTimes(tester, 1);
      await tester.pumpAndSettle();
      expect(find.text('Build info'), findsOneWidget);
      expect(find.text('development'), findsOneWidget);
      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
      expect(find.text('de.example.app'), findsOneWidget);
    });

    testWidgets('shows unknown when BASE_URL is missing', (tester) async {
      dotenv.loadFromString(envString: 'TENANT_ID=abc');
      await pumpDetector(tester);

      await tapTimes(tester, 10);
      await tester.pumpAndSettle();

      expect(find.text('unknown'), findsOneWidget);
      expect(find.text('production'), findsNothing);
    });

    testWidgets('resets the count after a pause of more than 2 seconds', (
      tester,
    ) async {
      await pumpDetector(tester);

      await tapTimes(tester, 9);
      await tester.pump(const Duration(seconds: 3));
      await tapTimes(tester, 1);
      await tester.pumpAndSettle();

      expect(find.text('Build info'), findsNothing);
    });
  });
}
