import 'dart:io';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/upload_ad/controller/upload_ad_controller.dart';
import 'package:template_b/feat/upload_ad/presentation/upload_ad_image_card.dart';
import 'package:template_b/feat/upload_ad/presentation/upload_ad_screen.dart';

import '../../helpers/small_features_fakes.dart';

class _FakePicker extends ImagePickerController {
  _FakePicker(this.result);
  final File? result;
  int calls = 0;

  @override
  Future<File?> pickImageWithDialog(BuildContext context) async {
    calls++;
    return result;
  }
}

void main() {
  testWidgets('screen renders form controls', (tester) async {
    await tester.pumpL10n(const UploadAdScreen());
    expect(find.text('upload_ad'), findsOneWidget);
    expect(find.text('add_package'), findsOneWidget);
    expect(find.byType(UploadAdImageCard), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(AppButton), findsOneWidget);
    expect(find.text('upload_image'), findsOneWidget);
  });

  testWidgets('link text field accepts input', (tester) async {
    await tester.pumpL10n(const UploadAdScreen());
    await tester.enterText(find.byType(TextFormField), 'https://x.de');
    expect(find.text('https://x.de'), findsOneWidget);
  });

  testWidgets('tapping image card picks image and stores it in state', (
    tester,
  ) async {
    final file = File('/tmp/does_not_exist_upload_ad.png');
    final picker = _FakePicker(file);
    await tester.pumpL10n(
      const UploadAdScreen(),
      overrides: [imagePickerControllerProvider.overrideWith(() => picker)],
    );
    await tester.tap(find.byType(UploadAdImageCard));
    await tester.pump();
    await tester.pump();
    expect(picker.calls, 1);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UploadAdScreen)),
    );
    expect(container.read(uploadAdControllerProvider).imageFile, same(file));
    // Placeholder text is replaced by the picked image.
    expect(find.text('upload_image'), findsNothing);
  });

  testWidgets('cancelled pick leaves placeholder', (tester) async {
    final picker = _FakePicker(null);
    await tester.pumpL10n(
      const UploadAdScreen(),
      overrides: [imagePickerControllerProvider.overrideWith(() => picker)],
    );
    await tester.tap(find.byType(UploadAdImageCard));
    await tester.pump();
    expect(picker.calls, 1);
    expect(find.text('upload_image'), findsOneWidget);
  });
}
