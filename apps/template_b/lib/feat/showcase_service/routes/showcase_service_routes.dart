import 'package:go_router/go_router.dart';
import 'package:template_b/feat/showcase_service/data/model/showcase_service_model.dart';
import 'package:template_b/feat/showcase_service/presentation/showcase_screen.dart';

enum ShowcaseServiceRoutes {
  screen('showcase-screen', '/showcase/screen');

  final String name;
  final String path;

  const ShowcaseServiceRoutes(this.name, this.path);
}

final showcaseServiceRoutes = <GoRoute>[
  GoRoute(
    path: ShowcaseServiceRoutes.screen.path,
    name: ShowcaseServiceRoutes.screen.name,
    builder: (context, state) {
      final service = state.extra as ShowcaseServiceModel;
      return ShowcaseScreen(service: service);
    },
  ),
];
