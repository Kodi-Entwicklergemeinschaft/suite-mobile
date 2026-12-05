import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import '../../controller/profile_controller.dart';
import '../widgets/profile_card_widget.dart';
import '../widgets/profile_logout_listener.dart';
import '../widgets/menu_item_widget.dart';
import 'package:common_components/src/widgets/common_web_view_widget/common_web_view_widget.dart';
import 'package:theme/theme.dart';

class MyProfileScreen extends BaseStatefulWidget {
  // When true, a themed image (lightBgImage/darkBgImage) renders below the
  // menu items — same `action.config` keys as the service_hub bottom-nav
  // tab (see SubServiceScreen).
  final bool showBgImage;
  final String? lightBgImage;
  final String? darkBgImage;

  const MyProfileScreen({
    super.key,
    this.showBgImage = false,
    this.lightBgImage,
    this.darkBgImage,
  });

  @override
  String get screenName => AppRouteConstants.myProfile.name;

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends BaseStatefulWidgetState<MyProfileScreen> {
  void _showLogoutConfirmDialog(BuildContext context) {
    CommonSheet.showConfirmation(
      context,
      title: 'sign_out'.tr,
      content: 'logout_confirm'.tr,
      confirmButtonText: 'sign_out'.tr,
      cancelButtonText: 'cancel'.tr,
      onConfirm: () {
        ref.read(profileControllerProvider.notifier).logout();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileControllerProvider);
    final isLoggedIn = ref.watch(authStateProvider);
    final homeState = ref.watch(homeProvider);

    return LogoutListener(
      child: Scaffold(
        appBar: CommonAppBar(
          title: 'my_profile'.tr,
          centerTitle: true,
          showBackButton: false,
          actions: [
            Center(
              child: Semantics(
                button: true,
                label: isLoggedIn ? 'sign_out'.tr : 'sign_in'.tr,
                child: GestureDetector(
                  onTap: () {
                    if (isLoggedIn) {
                      trackEvent(
                        AnalyticsEvent(
                          category: 'account',
                          action: 'signout_click',
                          name: 'my_account_screen',
                        ),
                      );
                      _showLogoutConfirmDialog(context);
                    } else {
                      context.pushNamed(AppRouteConstants.signIn.name);
                    }
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: ExcludeSemantics(
                      child: Text(
                        isLoggedIn ? 'sign_out'.tr : 'sign_in'.tr,
                        style: TextStyle(
                          color: ref
                              .watch(appThemeProvider)
                              .colors
                              .surfaceLight,
                          fontWeight: FontWeight.w600,
                          fontSize: 15.sp,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  final notifier = ref.read(profileControllerProvider.notifier);
                  await notifier.getProfile();
                  await notifier.getProfilePageConfig();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      // Show profile card only if logged in
                      if (isLoggedIn && profileState.data != null)
                        ProfileCardWidget(
                          image: profileState.data?.avatarUrl,
                          username: profileState.data?.displayLabel,
                          email: profileState.data?.email,
                          onTap: () => context.pushNamed(
                            AppRouteConstants.editProfile.name,
                          ),
                        ),

                      MenuItemWidget(
                        title: 'settings'.tr,
                        onTap: () {
                          trackEvent(
                            AnalyticsEvent(
                              category: 'account',
                              action: 'settings_open_click',
                              name: 'my_account_screen',
                            ),
                          );
                          context.pushNamed(AppRouteConstants.settings.name);
                        },
                      ),
                      for (final item in profileState.profilePageItems)
                        if (item.action?.config?.requireLogin != true ||
                            isLoggedIn)
                          MenuItemWidget(
                            title: item.title ?? '',
                            onTap: () {
                              trackEvent(
                                AnalyticsEvent(
                                  category: 'account',
                                  action: 'profile_item_open_click',
                                  name: item.slug ?? item.id ?? '',
                                ),
                              );
                              final action = item.action;
                              if (action != null) {
                                ref
                                    .read(templateBHandlerProvider)
                                    .executeAction(
                                      context,
                                      action,
                                      title: item.title,
                                    );
                              }
                            },
                          ),

                      if (homeState.faqData?.action?.config?.url?.isNotEmpty ==
                          true)
                        MenuItemWidget(
                          title: homeState.faqData?.title ?? 'faq'.tr,
                          onTap: () {
                            trackEvent(
                              AnalyticsEvent(
                                category: 'account',
                                action: 'faq_open_click',
                                name: 'my_account_screen',
                              ),
                            );
                            final faqUrl =
                                homeState.faqData?.action?.config?.url;
                            debugPrint("FAQ URL - $faqUrl");
                            if (faqUrl != null && faqUrl.isNotEmpty) {
                              ref
                                  .read(webViewHandlerProvider)
                                  .executeAction(
                                    context,
                                    CommonWebViewWidgetParams(
                                      url: faqUrl,
                                      title:
                                          homeState.faqData?.title ?? 'faq'.tr,
                                    ),
                                  );
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.showBgImage) ...[
              12.verticalSpace,
              _buildThemedBgImage(context),
              20.verticalSpace,
            ],
          ],
        ),
      ),
    );
  }

  // Fixed at the bottom of the screen (always visible, does not scroll with
  // the menu items above) when `showBgImage` is enabled.
  Widget _buildThemedBgImage(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageUrl = isDark ? widget.darkBgImage : widget.lightBgImage;
    if (imageUrl == null || imageUrl.isEmpty) return const SizedBox.shrink();

    return CommonImage(imagePath: imageUrl, fit: BoxFit.contain);
  }
}
