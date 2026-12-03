import 'package:flutter/widgets.dart';
import 'package:common_components/common_components.dart';
import 'package:go_router/go_router.dart';
import 'package:template_c/feat/profile/presentation/profile_bottom_sheet.dart';
import 'package:template_c/feat/template_app_bar_builder/template_app_bar.dart';

/// Branded [AppBarBuilder] for template_c feature screens.
/// Injected into feature packages so they render the app's own app bar.
///
/// The title is the bottom-nav tab's label, or the one the previous screen
/// passed via the route `extra` (`{'title': ...}`, see `FeatureHandler`);
/// [TemplateAppBar] falls back to the feature's own translation otherwise.
///
/// A back arrow is shown when the screen was pushed as its own route (e.g.
/// the waste calendar opened from a push notification), never on a tab.
AppBarBuilder templateAppBarBuilder = (context) => TemplateAppBar(
  title: _routeTitle(context),
  onProfileTap: () => showProfileBottomSheet(context),
  // Same rule as AppBar's automatic back button: true only when this screen's
  // own route sits on top of another. A bottom-nav tab lives in the root
  // bottom_nav route, so this stays false there even while a sheet or a
  // detail screen is open above it (Navigator.canPop() would turn true).
  showBackButton: ModalRoute.of(context)?.impliesAppBarDismissal ?? false,
);

/// Carries a bottom-nav tab's own label down to a registry feature screen
/// (which has no route `extra`), so its app bar matches the tab name.
class NavTabTitleScope extends InheritedWidget {
  const NavTabTitleScope({
    super.key,
    required this.title,
    required super.child,
  });

  final String? title;

  static String? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavTabTitleScope>()?.title;

  @override
  bool updateShouldNotify(NavTabTitleScope old) => old.title != title;
}

String? _routeTitle(BuildContext context) {
  final tabTitle = NavTabTitleScope.maybeOf(context)?.trim();
  if (tabTitle != null && tabTitle.isNotEmpty) return tabTitle;
  try {
    final extra = GoRouterState.of(context).extra;
    if (extra is Map) {
      final title = extra['title'];
      if (title is String && title.trim().isNotEmpty) return title;
    }
  } catch (_) {
    // Not under a GoRouter route (e.g. rendered as a bottom-nav tab).
  }
  return null;
}
