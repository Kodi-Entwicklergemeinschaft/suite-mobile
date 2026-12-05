import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

class GenericLocalityServiceScreen extends LocalitySelectionScreen {
  const GenericLocalityServiceScreen({
    super.key,
    super.serviceSlug,
    required this.screenName,
  });

  /// Distinct per route (e.g. `'locality-selection'`, `'defect-report-location'`)
  /// so analytics can tell each caller's locality picker apart even though
  /// they share this widget.
  @override
  final String screenName;

  @override
  String get defaultServiceSlug => 'locality-service';

  @override
  void onConfirmed(
    BuildContext context,
    WidgetRef ref,
    LocalityDeliveryModel delivery,
    LocalityModel selectedLocation,
  ) {
    final child = delivery.firstService;
    if (child == null) return;
    ref
        .read(templateBHandlerProvider)
        .executeAction(
          context,
          ActionResponseModel.fromLocalityChild(
            child,
            localityId: selectedLocation.id,
            localityName: selectedLocation.name,
          ),
          title: child.title,
        );
  }

  @override
  ConsumerState<GenericLocalityServiceScreen> createState() =>
      _GenericLocalityServiceScreenState();
}

class _GenericLocalityServiceScreenState
    extends LocalitySelectionScreenState<GenericLocalityServiceScreen> {}
