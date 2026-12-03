import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:template_c/router/app_routes.dart';
import 'package:template_c/router/feature_routes.dart';
import 'package:template_c/router/route_constant.dart';

/// Active navigator key — reassigned each time [routerProvider] rebuilds so
/// `navigatorKey.currentContext` always points to the current navigator.
GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  navigatorKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: navigatorKey,
    debugLogDiagnostics: true,
    initialLocation: RouteConstant.splash.path,
    routes: [...appRoute, ...featureRoute],
  );
});
