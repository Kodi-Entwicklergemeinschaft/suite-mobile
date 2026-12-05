import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/constants/action_constant.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/bottom_navigation/utils/tab_action_match.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:common_components/src/handler/feature_handler.dart';
import 'package:common_components/src/handler/launcher_handler.dart';
import 'package:template_b/feat/handler/service_hub_handler.dart';
import 'package:common_components/src/handler/action_handler.dart';
import 'package:common_components/src/widgets/common_web_view_widget/common_web_view_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/linkhub_service/data/model/linkhub_service_model.dart';
import 'package:template_b/feat/showcase_service/data/model/showcase_service_model.dart';
import 'package:template_b/feat/showcase_service/routes/showcase_service_routes.dart';
import 'package:template_b/feat/listing/controllers/locality_name_lookup_provider.dart';

final templateBHandlerProvider = Provider(
  (ref) => TemplateBHandler(
    ref: ref,
    featureHandler: ref.read(featureHandlerProvider),
    serviceHubHandler: ref.read(serviceHubHandlerProvider),
    webViewHandler: ref.read(webViewHandlerProvider),
    launcherHandler: ref.read(launcherHandler),
  ),
);

class TemplateBHandler implements ActionHandler<ActionResponseModel> {
  final Ref ref;
  FeatureHandler featureHandler;
  WebViewHandler webViewHandler;
  ServiceHubHandler serviceHubHandler;
  LauncherHandler launcherHandler;

  TemplateBHandler({
    required this.ref,
    required this.featureHandler,
    required this.serviceHubHandler,
    required this.webViewHandler,
    required this.launcherHandler,
  });

  @override
  Future<void> executeAction(
    BuildContext context,
    data, {
    String? title,
    bool emitOpenEvent = true,
    Map<String, dynamic>? navigationContext,
  }) async {
    // Auth guard — if action requires login and user is not logged in, show login sheet
    if (data.config?.requireLogin == true) {
      final isLoggedIn = ref.read(authStateProvider);
      if (!isLoggedIn) {
        await CommonSheet.show(
          context,
          title: 'sign_in'.tr,
          content: 'please_login_to_continue'.tr,
          confirmButtonText: 'sign_in'.tr,
          cancelButtonText: 'cancel'.tr,
          onConfirm: () {
            if (context.mounted) {
              context.pushNamed(AppRouteConstants.signIn.name);
            }
          },
        );
        return;
      }
    }

    final type = ActionConstant.fromName(data.type);

    switch (type) {
      case ActionConstant.serviceHub:
        serviceHubHandler.executeAction(context, data, title: title);
        break;
      case ActionConstant.urlWebview:
        if (data.config?.url != null && data.config!.url!.isNotEmpty) {
          // Callers that already track their own tap (e.g. category_click,
          // service_card_click, subservice_open) pass emitOpenEvent: false
          // so this doesn't double-count the same tap as a second event.
          if (emitOpenEvent) {
            ref
                .read(analyticsServiceProvider)
                .logEvent(
                  AnalyticsEvent(
                    // BE matches name back to their own DB slug for
                    // translation — bare slug, not the display title. Callers
                    // set data.serviceSlug from the tapped item before reaching
                    // this handler (see services_screen.dart, home_mapper.dart).
                    category: 'Service',
                    action: 'click',
                    name: data.serviceSlug ?? title ?? '',
                  ),
                );
          }
          webViewHandler.executeAction(
            context,
            CommonWebViewWidgetParams(
              url: data.config!.url!,
              title: title ?? '',
              requiredShortCode: data.config?.requiredShortCode ?? false,
            ),
          );
        }
        break;
      case ActionConstant.feature || ActionConstant.category:
        final slug = data.target;
        if (slug == null) {
          debugPrint('executeAction: could not resolve feature slug, skipping');
          break;
        }
        // If this slug is already a live bottom-nav tab, switch to it instead
        // of pushing a duplicate screen on top of the shell.
        if (_switchToBottomNavTabIfMatch(context, data)) break;
        final config = <String, dynamic>{
          ...?data.config?.toJson(),
          if (data.tenantServiceId != null)
            'tenantServiceId': data.tenantServiceId,
          if (data.localityId != null) 'localityId': data.localityId,
          if (data.serviceSlug != null) 'serviceSlug': data.serviceSlug,
          // Caller-side context (e.g. the tapped listing's id) — spread last
          // so it wins over backend-authored config keys.
          ...?navigationContext,
        };
        featureHandler.executeAction(
          context,
          FeatureHandlerParams(
            featureSlug: slug,
            config: config.isNotEmpty ? config : null,
          ),
          title: title,
        );
        break;
      case ActionConstant.urlBrowser:
        debugPrint(
          'SHORT CODE NEED = ${data.config?.requiredShortCode ?? false}',
        );

        // See emitOpenEvent comment on the urlWebview case above — same
        // double-count guard applies here.
        if (emitOpenEvent) {
          ref
              .read(analyticsServiceProvider)
              .logEvent(
                AnalyticsEvent(
                  // BE matches name back to their own DB slug for
                  // translation — bare slug when available (see comment on
                  // in_app_web_open above), title as a fallback for entry points
                  // that don't set data.serviceSlug (e.g. bottom nav url_browser).
                  category: 'Service',
                  action: 'click',
                  name: data.serviceSlug ?? title ?? '',
                ),
              );
        }
        launcherHandler.executeAction(
          context,
          data.config!.url!,
          shortCodeRequired: data.config?.requiredShortCode ?? false,
        );
        break;
      case ActionConstant.linkHub:
        // Backend doesn't send a locality name/id on this action when it
        // auto-resolves straight to linkhub for a single-locality user
        // (skipping the locality-selection picker, which is where the name
        // normally comes from). Fall back to the user's own locality
        // selection state in that case.
        var localityName = data.localityName;
        if (localityName == null) {
          try {
            localityName = await ref.read(selectedLocalityNameProvider.future);
          } catch (_) {
            localityName = null;
          }
        }
        if (context.mounted) {
          context.pushNamed(
            AppRouteConstants.linkhubScreen.name,
            extra: LinkhubServiceModel.fromAction(
              id: data.tenantServiceId ?? data.target ?? '',
              title: title ?? '',
              image: data.serviceImage,
              config: data.config,
              variant: data.variant,
              localityName: localityName,
            ),
          );
        }
        break;
      case ActionConstant.showcase:
        if (context.mounted) {
          context.pushNamed(
            ShowcaseServiceRoutes.screen.name,
            extra: ShowcaseServiceModel.fromAction(
              id: data.tenantServiceId ?? data.target ?? '',
              title: title ?? '',
              image: data.serviceImage,
              description: data.serviceDescription,
              action: data,
            ),
          );
        }
        break;
      default:
        debugPrint('Unknown action type: $type');
    }
  }

  /// If a bottom-nav tab already shows the screen [action] would open, pop
  /// back to the shell (no-op if already there) and switch to that tab
  /// instead of pushing a duplicate screen. Returns whether a tab matched.
  ///
  /// Matching is done by [tabShowsAction], not by `target` alone: every
  /// category action shares `target: "category"`, so a target-only match
  /// sent News, Parish Newsletters, etc. to whichever category tab came
  /// first (e.g. Events).
  bool _switchToBottomNavTabIfMatch(
    BuildContext context,
    ActionResponseModel action,
  ) {
    final tabs = ref
        .read(bottomNavigationProvider)
        .bottomNavigationConfigResponseModel
        ?.data;
    final index = indexOfTabShowingAction(tabs, action);
    if (index < 0) return false;

    while (context.canPop()) {
      context.pop();
    }
    ref.read(bottomNavigationProvider.notifier).setSelectedIndex(index);
    return true;
  }
}
