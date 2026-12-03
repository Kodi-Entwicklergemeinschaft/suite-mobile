import 'package:common_components/src/animations/fade_in_widget.dart';
import 'package:common_components/src/animations/fade_out_widget.dart';
import 'package:common_components/src/animations/move_up_image.dart';
import 'package:common_components/src/animations/slide_common_image_partial.dart';
import 'package:common_components/src/animations/slide_fade_in_stateful.dart';
import 'package:common_components/src/animations/slide_fade_in_widget.dart';
import 'package:common_components/src/animations/slide_in_out_widget.dart';
import 'package:common_components/src/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  group('FadeInWidget', () {
    testWidgets('fades in to the target opacity', (tester) async {
      await tester.pumpWidgetApp(
        const FadeInWidget(
          fadeDuration: Duration(milliseconds: 200),
          child: Text('fade-in'),
        ),
      );
      expect(find.text('fade-in'), findsOneWidget);
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FadeInWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        0,
      );
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FadeInWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
      );
    });

    testWidgets('honours start delay and target opacity', (tester) async {
      await tester.pumpWidgetApp(
        const FadeInWidget(
          fadeDuration: Duration(milliseconds: 100),
          startDelay: Duration(milliseconds: 50),
          targetOpacity: 0.5,
          child: Text('delayed'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FadeInWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        0.5,
      );
    });
  });

  group('FadeOutWidget', () {
    testWidgets('fades out to the target opacity', (tester) async {
      await tester.pumpWidgetApp(
        const FadeOutWidget(
          fadeDuration: Duration(milliseconds: 150),
          child: Text('fade-out'),
        ),
      );
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FadeOutWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
      );
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FadeOutWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        0,
      );
    });
  });

  group('SlideFadeIn', () {
    testWidgets('animates from offset to zero', (tester) async {
      await tester.pumpWidgetApp(
        const SlideFadeIn(
          duration: Duration(milliseconds: 100),
          offset: Offset(0, 1),
          child: Text('slide-fade'),
        ),
      );
      final initial = tester.widget<AnimatedSlide>(
        find
            .descendant(
              of: find.byType(SlideFadeIn),
              matching: find.byType(AnimatedSlide),
            )
            .first,
      );
      expect(initial.offset, const Offset(0, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final resolved = tester.widget<AnimatedSlide>(
        find
            .descendant(
              of: find.byType(SlideFadeIn),
              matching: find.byType(AnimatedSlide),
            )
            .first,
      );
      expect(resolved.offset, Offset.zero);
    });
  });

  group('SlideFadeInWidget', () {
    testWidgets('renders both transitions and settles at zero', (tester) async {
      await tester.pumpWidgetApp(
        const SlideFadeInWidget(
          duration: Duration(milliseconds: 100),
          child: Text('widget'),
        ),
      );
      expect(find.byType(SlideFadeInWidget), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      final slide = tester.widget<SlideTransition>(
        find
            .descendant(
              of: find.byType(SlideFadeInWidget),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      expect(slide.position.value, Offset.zero);
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(SlideFadeInWidget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
      );
    });
  });

  group('SlideInOutWidget', () {
    testWidgets('slides in from the left', (tester) async {
      await tester.pumpWidgetApp(
        const SlideInOutWidget(
          duration: Duration(milliseconds: 100),
          direction: SlideDirection.left,
          child: Text('left'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final slide = tester.widget<SlideTransition>(
        find
            .descendant(
              of: find.byType(SlideInOutWidget),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      expect(slide.position.value, Offset.zero);
    });

    testWidgets('animate false does not start moving', (tester) async {
      await tester.pumpWidgetApp(
        const SlideInOutWidget(
          animate: false,
          direction: SlideDirection.up,
          child: Text('static'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final slide = tester.widget<SlideTransition>(
        find
            .descendant(
              of: find.byType(SlideInOutWidget),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      expect(slide.position.value, const Offset(0, 1));
    });

    testWidgets('toggling animate runs then reverses', (tester) async {
      final animate = ValueNotifier(false);
      addTearDown(animate.dispose);
      await tester.pumpWidgetApp(
        ValueListenableBuilder<bool>(
          valueListenable: animate,
          builder: (context, value, _) => SlideInOutWidget(
            animate: value,
            duration: const Duration(milliseconds: 100),
            direction: SlideDirection.right,
            child: const Text('toggle'),
          ),
        ),
      );
      animate.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      animate.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final slide = tester.widget<SlideTransition>(
        find
            .descendant(
              of: find.byType(SlideInOutWidget),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      expect(slide.position.value.dx, lessThan(0));
    });
  });

  group('MoveUpWithFiller', () {
    testWidgets('moves the child up when animate is true', (tester) async {
      await tester.pumpWidgetApp(
        const MoveUpWithFiller(
          animate: true,
          distance: 100,
          filler: Text('filler'),
          child: Text('moving'),
        ),
      );
      expect(find.text('filler'), findsOneWidget);
      final slide = tester.widget<AnimatedSlide>(
        find
            .descendant(
              of: find.byType(MoveUpWithFiller),
              matching: find.byType(AnimatedSlide),
            )
            .first,
      );
      expect(slide.offset.dy, lessThan(0));
    });

    testWidgets('stays put when animate is false', (tester) async {
      await tester.pumpWidgetApp(
        const MoveUpWithFiller(animate: false, child: Text('still')),
      );
      final slide = tester.widget<AnimatedSlide>(
        find
            .descendant(
              of: find.byType(MoveUpWithFiller),
              matching: find.byType(AnimatedSlide),
            )
            .first,
      );
      expect(slide.offset, Offset.zero);
    });
  });

  group('SlideCommonImagePartial', () {
    testWidgets('renders the mapped image inside a clip', (tester) async {
      await tester.pumpWidgetApp(
        const SizedBox(
          width: 300,
          height: 200,
          child: SlideCommonImagePartial(image: CommonImage(imagePath: '')),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(SlideCommonImagePartial),
          matching: find.byType(ClipRect),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SlideCommonImagePartial),
          matching: find.byType(Transform),
        ),
        findsWidgets,
      );
    });

    testWidgets('runs forward then snaps when animate flips', (tester) async {
      final animate = ValueNotifier(false);
      final forward = ValueNotifier(true);
      addTearDown(animate.dispose);
      addTearDown(forward.dispose);
      await tester.pumpWidgetApp(
        ValueListenableBuilder<bool>(
          valueListenable: animate,
          builder: (context, a, _) => ValueListenableBuilder<bool>(
            valueListenable: forward,
            builder: (context, f, _) => SizedBox(
              width: 300,
              height: 200,
              child: SlideCommonImagePartial(
                animate: a,
                slideForward: f,
                duration: const Duration(milliseconds: 100),
                image: const CommonImage(imagePath: ''),
              ),
            ),
          ),
        ),
      );
      animate.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      forward.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      animate.value = false;
      await tester.pump();
      expect(find.byType(SlideCommonImagePartial), findsOneWidget);
    });
  });

  group('FillWindowSlide', () {
    testWidgets('renders a clipped image', (tester) async {
      await tester.pumpWidgetApp(
        const SizedBox(
          width: 300,
          height: 200,
          child: FillWindowSlide(image: CommonImage(imagePath: '')),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(FillWindowSlide),
          matching: find.byType(ClipRect),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(FillWindowSlide),
          matching: find.byType(Positioned),
        ),
        findsOneWidget,
      );
    });

    testWidgets('animate flips run and snap', (tester) async {
      final animate = ValueNotifier(false);
      addTearDown(animate.dispose);
      await tester.pumpWidgetApp(
        ValueListenableBuilder<bool>(
          valueListenable: animate,
          builder: (context, value, _) => SizedBox(
            width: 300,
            height: 200,
            child: FillWindowSlide(
              animate: value,
              duration: const Duration(milliseconds: 100),
              image: const CommonImage(imagePath: ''),
            ),
          ),
        ),
      );
      animate.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      animate.value = false;
      await tester.pump();
      expect(find.byType(FillWindowSlide), findsOneWidget);
    });
  });
}
