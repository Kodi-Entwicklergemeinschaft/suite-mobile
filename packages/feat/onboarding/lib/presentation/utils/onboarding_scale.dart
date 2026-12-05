import 'package:flutter/widgets.dart';

/// Standalone replacement for `flutter_screenutil`'s `.w`/`.h`/`.sp`/`.r`
/// extensions, scoped entirely to this package.
///
/// Why this exists: `flutter_screenutil`'s `ScreenUtil` is a process-wide
/// singleton (`ScreenUtil._instance`). Every `ScreenUtilInit` — no matter
/// where it sits in the tree — calls `ScreenUtil.configure(...)` on that same
/// singleton on every build. Host apps (template_a, template_b, ...) each
/// have their own root-level `ScreenUtilInit` with their own `designSize`.
/// This package's widgets were authored against a fixed reference
/// (490x1070, matching template_a's own root ScreenUtilInit) — so nesting a
/// second `ScreenUtilInit` around just this package's tree seems reasonable,
/// but it isn't: it overwrites the *same global instance* the host app's
/// root ScreenUtilInit configured, and nothing restores the host's
/// designSize when this package's screen is disposed. The result: after
/// visiting onboarding once, the *entire* host app silently starts scaling
/// off 490x1070 — e.g. template_b (designSize 375x812) renders everything
/// oversized app-wide, not just onboarding.
///
/// [OnboardingScale] scales off `MediaQuery.sizeOf(context)` directly, so it
/// never touches `ScreenUtil()` and has no cross-screen/cross-app side
/// effects. It's a plain ratio against whatever `designSize` [attach] is
/// given — same math `flutter_screenutil` does, just without the shared
/// mutable singleton.
///
/// Note this still keeps its own scale factors in static fields, same as
/// `flutter_screenutil` does — so it's process-wide across every
/// [OnboardingScreen] instance, just no longer shared with the host app's
/// own `ScreenUtil()`. That's fine as long as at most one [OnboardingScreen]
/// is ever building at a time (true today); revisit if that ever changes
/// (e.g. two concurrent instances in nested navigators).
///
/// Scope: this only covers `.w`/`.h`/`.sp`/`.r` call sites in THIS package
/// that were switched over to this extension. Shared widgets from
/// `common_components` (e.g. `AppButton`, `CommonText`) that do their own
/// internal `flutter_screenutil` sizing still read the host app's ambient
/// `ScreenUtil()` singleton, same as before — this class does not, and
/// cannot, change that.
abstract final class OnboardingScale {
  /// Fallback reference used only if a host app doesn't pass its own
  /// `designSize` to [OnboardingScreen]. Matches template_a's own
  /// `ScreenUtilInit` (`refW`/`refH` in template_a's `main.dart`), which is
  /// what this package's `.w`/`.h`/`.sp`/`.r` values were originally
  /// authored against. Every host app should still pass its own explicitly
  /// rather than rely on this matching by coincidence — see
  /// [OnboardingScreen.designSize].
  static const Size defaultDesignSize = Size(496, 1075);

  /// Current scale factors, refreshed once per frame from whichever
  /// [BuildContext] calls [attach]. Widgets then read `.w`/`.h`/`.sp`/`.r`
  /// via the [num] extension below without needing a context of their own,
  /// mirroring how `flutter_screenutil`'s extensions read from its
  /// singleton — but this state lives only for as long as an
  /// [OnboardingScale]-attached widget is on screen, and is naturally
  /// recomputed (not left stale) on the next attach.
  static double _scaleWidth = 1;
  static double _scaleHeight = 1;

  /// Call once near the root of this package's widget tree (see
  /// [OnboardingScreen]) so `.w`/`.h`/`.sp`/`.r` reflect the current device
  /// size. Cheap enough to call on every build.
  ///
  /// Uses [MediaQuery.sizeOf] rather than [MediaQuery.of] so this only
  /// depends on (and only rebuilds for) a change in screen size — not
  /// keyboard insets, padding, text scale, etc., all of which are also part
  /// of `MediaQueryData` but irrelevant here.
  ///
  /// [designSize] should be whatever reference size the host app's own
  /// design was built against — each template can (and, if its Figma design
  /// differs, should) pass its own rather than relying on
  /// [defaultDesignSize].
  static void attach(
    BuildContext context, {
    Size designSize = defaultDesignSize,
  }) {
    final size = MediaQuery.sizeOf(context);
    _scaleWidth = size.width / designSize.width;
    _scaleHeight = size.height / designSize.height;
  }

  static double scaleWidth(num value) => value * _scaleWidth;

  static double scaleHeight(num value) => value * _scaleHeight;

  /// Radius/diameter scale uses the smaller of the two axes, same convention
  /// as `flutter_screenutil`'s `.r`, so circular UI doesn't stretch.
  static double scaleRadius(num value) =>
      value * (_scaleWidth < _scaleHeight ? _scaleWidth : _scaleHeight);

  /// Matches `flutter_screenutil`'s `minTextAdapt: true` font-scaling
  /// convention (all three templates set that flag) — `.sp` scales by the
  /// SMALLER of the two axes, not just width, so text doesn't render
  /// oversized on a device whose aspect ratio is shorter/wider than
  /// [designSize].
  static double scaleFontSize(num value) =>
      value * (_scaleWidth < _scaleHeight ? _scaleWidth : _scaleHeight);
}

extension OnboardingScaleExtension on num {
  double get w => OnboardingScale.scaleWidth(this);

  double get h => OnboardingScale.scaleHeight(this);

  double get r => OnboardingScale.scaleRadius(this);

  double get sp => OnboardingScale.scaleFontSize(this);
}
