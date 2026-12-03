import 'dart:developer';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/utils/utility_methods.dart';
import 'package:template_c/feat/handler/template_c_handler.dart';
import 'package:template_c/feat/home/constants/home_screen_constant.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/home/data/models/home_config.dart';
import 'package:template_c/feat/home/state/home_state.dart';
import 'package:template_c/feat/home/widgets/banner_widget.dart';
import 'package:template_c/feat/home/widgets/home_action_card.dart';
import 'package:template_c/feat/home/widgets/listing/listing_family_key.dart';
import 'package:template_c/feat/home/widgets/listing/listing_widget.dart'
    show ListingWidget, kHideEmptySliders;
import 'package:template_c/feat/listing/controller/listing_controller.dart';

class HomeDefaultView extends BaseStatelessWidget {
  final HomeState state;

  const HomeDefaultView({super.key, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pref = ref.watch(preferenceManagerProvider);
    final savedLocation = pref.getStringOrNull(StorageKeys.selectedLocation);

    final widgets = <Widget>[];

    HomeScreenConstant? prevVariant;

    for (final component in state.components) {
      if (!component.visible) continue;
      if (kHideEmptySliders && _isListingComponentEmpty(ref, component)) {
        continue;
      }

      final isV1 = component.variant == HomeScreenConstant.contentSliderV1;
      final prevWasV1 = prevVariant == HomeScreenConstant.contentSliderV1;

      if (widgets.isNotEmpty && !isV1 && !prevWasV1) {
        widgets.add(Divider(height: 120.h, thickness: 8.h));
      } else if (widgets.isNotEmpty) {
        widgets.add(SizedBox(height: 60.h));
      }

      widgets.add(_buildComponent(context, ref, component, savedLocation));

      prevVariant = component.variant;
    }

    // Banner always renders last — "Personalize your app" is a bottom
    // call-to-action, not an inline content slider.
    widgets.add(
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: HeadlineBannerWidget(onActionTap: () {}),
      ),
    );

    widgets.add(SizedBox(height: 120.h));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widgets,
    );
  }

  /// Called by [HomeScreen]'s shared `RefreshIndicator` when this is the
  /// active tab.
  static Future<void> refresh(WidgetRef ref) async {
    final freshComponents = await ref
        .read(homeControllerProvider.notifier)
        .refreshDefaultView();
    log(
      'Home Screen refresh keys ${freshComponents.map((e) => e.key).toList()}',
      name: 'ListingWidget',
    );
    await Future.wait([
      for (final entry in freshComponents)
        ref
            .read(listingControllerProvider(entry.key).notifier)
            .refreshWithFilter(entry.filter),
    ]);
  }

  /// Whether [component] renders a data-driven [ListingWidget] that has
  /// come back empty, so it should be skipped entirely (like an invisible
  /// component) instead of leaving a bare header + surrounding spacer.
  bool _isListingComponentEmpty(WidgetRef ref, ContentSliderConfig component) {
    final action = component.action;
    final hasInlineItems =
        component.items != null && component.items!.isNotEmpty;
    final isDirectAction =
        action != null && action.type != null && action.type != 'category';
    // HomeActionCard components are config-driven and never empty.
    if (isDirectAction || hasInlineItems) return false;

    final listingState = ref.watch(
      listingControllerProvider(
        ListingFamilyKey.of(component.variant, component.uniqueKey),
      ),
    );
    return listingState.stateConstant == StateConstant.success &&
        listingState.listingModel.isEmpty;
  }

  Widget _buildComponent(
    BuildContext context,
    WidgetRef ref,
    ContentSliderConfig component,
    String? savedLocation,
  ) {
    final isV1 = component.variant == HomeScreenConstant.contentSliderV1;
    final filterKey = component.uniqueKey;
    final filter = component.toListingFilter();
    final title = resolveLabel(
      component.label,
      selectedLocation: savedLocation,
    );

    // Non-category action or inline items list — render HomeActionCard,
    // never fetch listings.
    final action = component.action;
    final hasInlineItems =
        component.items != null && component.items!.isNotEmpty;
    final isDirectAction =
        action != null && action.type != null && action.type != 'category';
    if (isDirectAction || hasInlineItems) {
      return HomeActionCard(config: component);
    }

    // V1 (highlights) — no action, no see-all
    if (isV1) {
      return ListingWidget(
        variant: component.variant,
        filterKey: filterKey,
        initialFilter: filter,
        sectionTitle: title,
        showActionChevron: false,
      );
    }

    // V2 / V3 — wire see-all through the template handler
    final handler = ref.read(templateCHandlerProvider);

    return ListingWidget(
      key: Key(title),
      variant: component.variant,
      filterKey: filterKey,
      initialFilter: filter,
      sectionTitle: title,
      actionLabel: 'home_all_events'.tr,
      onSeeAllTap: action != null
          ? () => handler.executeAction(
              context,
              action,
              title: title,
              filter: filter,
              familyKey: filterKey,
            )
          : null,
    );
  }
}
