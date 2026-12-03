import 'package:common_components/src/services/share_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

class _FakeSharePlatform extends SharePlatform {
  String? text;
  String? subject;
  Rect? origin;

  @override
  Future<ShareResult> share(
    String text, {
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    this.text = text;
    this.subject = subject;
    origin = sharePositionOrigin;
    return const ShareResult('ok', ShareResultStatus.success);
  }
}

void main() {
  late _FakeSharePlatform platform;

  setUp(() {
    platform = _FakeSharePlatform();
    SharePlatform.instance = platform;
  });

  group('shareEvent', () {
    test('shares title and website', () async {
      await shareEvent(
        title: 'Market day',
        dateLine: '12 June',
        address: 'Main st',
        websiteUrl: 'https://example.com',
      );
      expect(platform.text, 'Market day\n\nhttps://example.com');
      expect(platform.origin, isNotNull);
      expect(platform.origin!.width, 1);
    });

    test('omits empty website', () async {
      await shareEvent(title: 'Market day', websiteUrl: '');
      expect(platform.text, 'Market day');
    });

    testWidgets('uses the widget rect as origin', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              key: key,
              width: 120,
              height: 60,
              child: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => shareEvent(title: 'T', context: context),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      final box = key.currentContext!.findRenderObject() as RenderBox;
      expect(platform.origin, box.localToGlobal(Offset.zero) & box.size);
    });
  });

  group('shareListing', () {
    test('shares all parts', () async {
      await shareListing(
        title: 'Listing',
        summary: 'Summary',
        url: 'https://example.com/l',
      );
      expect(platform.text, 'Listing\n\nSummary\n\nhttps://example.com/l');
    });

    test('omits empty optionals', () async {
      await shareListing(title: 'Listing', summary: '', url: '');
      expect(platform.text, 'Listing');
      expect(platform.origin, isNotNull);
    });

    testWidgets('uses the widget rect as origin', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            key: key,
            width: 200,
            height: 80,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => shareListing(title: 'L', context: context),
                child: const Text('share'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('share'));
      await tester.pumpAndSettle();
      final box = key.currentContext!.findRenderObject() as RenderBox;
      expect(platform.origin, box.localToGlobal(Offset.zero) & box.size);
    });
  });
}
