import 'package:flutter/widgets.dart';
import 'package:common_components/common_components.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';

/// Branded [AppBarBuilder] for template_b feature screens.
/// Injected into feature packages so they render the app's own app bar
/// instead of falling back to the feature package's generic default.
///
/// The title is the one the previous screen passed via the route `extra`
/// (`{'title': ...}`, see `FeatureHandler`) so it matches the service name
/// the user tapped; falls back to the feature's own translation otherwise.
AppBarBuilder templateAppBarBuilder = (context) =>
    CommonAppBar(title: _routeTitle(context) ?? 'waste_calendar_title'.tr);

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
