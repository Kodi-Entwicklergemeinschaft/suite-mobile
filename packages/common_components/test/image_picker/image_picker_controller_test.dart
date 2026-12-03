import 'dart:io';

import 'package:common_components/src/widgets/image_picker/controller/image_compression.dart';
import 'package:common_components/src/widgets/image_picker/controller/image_picker_controller.dart';
import 'package:common_components/src/widgets/image_picker/state/image_picker_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../helpers/provider_container.dart';
import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  group('ImagePickerController', () {
    test('provider builds an empty state', () {
      final container = makeContainer();
      expect(
        container.read(imagePickerControllerProvider),
        isA<ImagePickerState>(),
      );
    });

    test('getFileFromXFile returns null for null input', () {
      final container = makeContainer();
      final controller = container.read(imagePickerControllerProvider.notifier);
      expect(controller.getFileFromXFile(null), isNull);
    });

    test('getFileFromXFile wraps the path in a File', () {
      final container = makeContainer();
      final controller = container.read(imagePickerControllerProvider.notifier);
      final file = controller.getFileFromXFile(XFile('/tmp/a.png'));
      expect(file, isA<File>());
      expect(file!.path, '/tmp/a.png');
    });

    test('getFilePathFromXFile returns the path', () {
      final container = makeContainer();
      final controller = container.read(imagePickerControllerProvider.notifier);
      expect(controller.getFilePathFromXFile(null), isNull);
      expect(
        controller.getFilePathFromXFile(XFile('/tmp/b.jpg')),
        '/tmp/b.jpg',
      );
    });

    testWidgets('pickGalleryImagesWithDialog returns null when limit is zero', (
      tester,
    ) async {
      late BuildContext ctx;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox();
            },
          ),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
        listen: false,
      );
      final controller = container.read(imagePickerControllerProvider.notifier);
      final result = await controller.pickGalleryImagesWithDialog(
        ctx,
        limit: 0,
      );
      expect(result, isNull);
    });
  });

  group('dialogs', () {
    Future<BuildContext> pumpHost(WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidgetApp(
        Scaffold(
          body: Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox();
            },
          ),
        ),
      );
      return ctx;
    }

    void popDialog(WidgetTester tester, Finder anchor) {
      Navigator.of(tester.element(anchor)).pop();
    }

    testWidgets('pickImageWithDialog renders the source options', (
      tester,
    ) async {
      final ctx = await pumpHost(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
        listen: false,
      );
      final controller = container.read(imagePickerControllerProvider.notifier);
      final future = controller.pickImageWithDialog(ctx);
      await tester.pumpAndSettle();
      expect(find.text('select_image_source'), findsOneWidget);
      expect(find.text('gallery'), findsOneWidget);
      expect(find.text('camera'), findsOneWidget);
      popDialog(tester, find.text('gallery'));
      await tester.pumpAndSettle();
      expect(await future, isNull);
    });

    testWidgets('pickGalleryImagesWithDialog renders gallery and camera', (
      tester,
    ) async {
      final ctx = await pumpHost(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
        listen: false,
      );
      final controller = container.read(imagePickerControllerProvider.notifier);
      final future = controller.pickGalleryImagesWithDialog(ctx, limit: 3);
      await tester.pumpAndSettle();
      expect(find.text('select_image_source'), findsOneWidget);
      expect(find.text('gallery'), findsOneWidget);
      popDialog(tester, find.text('gallery'));
      await tester.pumpAndSettle();
      expect(await future, isNull);
    });

    testWidgets('pickFeatureMediaWithDialog renders pdf and images options', (
      tester,
    ) async {
      final ctx = await pumpHost(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
        listen: false,
      );
      final controller = container.read(imagePickerControllerProvider.notifier);
      final future = controller.pickFeatureMediaWithDialog(ctx);
      await tester.pumpAndSettle();
      expect(find.text('choose_file_type'), findsOneWidget);
      expect(find.text('file_type_pdf'), findsOneWidget);
      expect(find.text('file_type_images'), findsOneWidget);
      popDialog(tester, find.text('file_type_pdf'));
      await tester.pumpAndSettle();
      expect(await future, isNull);
    });

    testWidgets('pickMediaWithDialog renders gallery, camera and files', (
      tester,
    ) async {
      final ctx = await pumpHost(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
        listen: false,
      );
      final controller = container.read(imagePickerControllerProvider.notifier);
      final future = controller.pickMediaWithDialog(ctx, allowMultiple: true);
      await tester.pumpAndSettle();
      expect(find.text('select_upload_source'), findsOneWidget);
      expect(find.text('gallery'), findsOneWidget);
      expect(find.text('camera'), findsOneWidget);
      expect(find.text('files'), findsOneWidget);
      popDialog(tester, find.text('gallery'));
      await tester.pumpAndSettle();
      expect(await future, isEmpty);
    });
  });

  group('compressFile', () {
    test('returns SVG files unchanged', () async {
      final svg = XFile('/tmp/picture.svg');
      final result = await compressFile(svg);
      expect(result.path, '/tmp/picture.svg');
    });

    test('matches the SVG extension case-insensitively', () async {
      final svg = XFile('/tmp/PICTURE.SVG');
      final result = await compressFile(svg);
      expect(result.path, '/tmp/PICTURE.SVG');
    });
  });
}
