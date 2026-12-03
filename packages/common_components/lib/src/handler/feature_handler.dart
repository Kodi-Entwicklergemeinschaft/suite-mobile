import 'package:flutter/src/widgets/framework.dart';
import 'package:common_components/src/handler/action_handler.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final featureHandlerProvider = Provider((ref) => FeatureHandler());

class FeatureHandler implements ActionHandler<FeatureHandlerParams> {
  @override
  void executeAction(
    BuildContext context,
    FeatureHandlerParams data, {
    String? title,
  }) {
    // Generic navigation: merge config and title into route extra, whichever
    // are present — title must not be dropped just because config is empty
    // (e.g. features that need no config, like the trolley-maker dashboard).
    final extra = {...?data.config, if (title != null) 'title': title};
    context.pushNamed(
      data.featureSlug,
      queryParameters: data.queryParameters ?? const {},
      extra: extra.isNotEmpty ? extra : null,
    );
  }
}

class FeatureHandlerParams {
  final String featureSlug;
  final Map<String, dynamic>? config;

  /// Caller-supplied navigation context (e.g. an entity id, the origin
  /// screen's cache key) — travels as query params, never merged into
  /// [config], which is backend-authored destination data.
  final Map<String, String>? queryParameters;

  FeatureHandlerParams({
    required this.featureSlug,
    this.config,
    this.queryParameters,
  });
}
