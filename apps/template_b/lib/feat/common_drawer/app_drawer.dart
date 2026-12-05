import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/presentation/screens/help_support_screen.dart';
import 'package:template_b/routes/app_routes.dart';

import 'common_drawer.dart';

/// Builds the app drawer once. Use this wherever a drawer is needed (e.g. home, services).
Widget buildAppDrawer(BuildContext context, WidgetRef ref) {
  final isLoggedIn = ref.watch(authStateProvider);
  // Same profile-page-config API the My Profile screen renders its menu
  // from (`ProfileNotifier.getProfilePageConfig`, fetched once on
  // `profileControllerProvider` build) — kept in sync so the drawer always
  // shows the same CMS-driven items as the profile page.
  final profileState = ref.watch(profileControllerProvider);

  final analytics = ref.read(analyticsServiceProvider);

  final fullName = [
    profileState.data?.firstName,
    profileState.data?.lastName,
  ].where((name) => name != null && name.isNotEmpty).join(' ');

  final displayName = profileState.data?.displayName;
  final profileUsername = (displayName?.isNotEmpty == true)
      ? displayName
      : (fullName.isNotEmpty ? fullName : profileState.data?.username);

  return CommonDrawer(
    title: 'profile'.tr,
    logoutLabel: 'logout'.tr,
    signInLabel: 'sign_in'.tr,
    isLoggedIn: isLoggedIn,
    profileImage: profileState.data?.avatarUrl,
    profileUsername: profileUsername,
    profileEmail: profileState.data?.email,
    onProfileTap: () => context.pushNamed(AppRouteConstants.editProfile.name),
    items: [
      // Hardcoded app-side entry (not sourced from getProfilePageConfig) —
      // always shown first, ahead of the CMS-driven items below. Navigates
      // to HelpSupportScreen, which hardcodes its own Feedback/FAQ
      // content.
      CommonDrawerItem(
        title: 'help_support'.tr,
        leading: Icon(Icons.help_outline, size: 24.w),
        onTap: () {
          analytics.logEvent(
            const AnalyticsEvent(
              category: 'account',
              action: 'help_support_open_click',
              name: 'app_drawer',
            ),
          );
          context.pushNamed(
            AppRouteConstants.helpSupport.name,
            extra: HelpSupportScreenParams(title: 'help_support'.tr),
          );
        },
      ),
      // CMS-driven items come next, ahead of the fixed Settings/Profile
      // Settings rows below.
      for (final item in profileState.profilePageItems)
        if (item.action?.config?.requireLogin != true || isLoggedIn)
          CommonDrawerItem(
            title: item.title ?? '',
            leading: (item.icon?.isNotEmpty ?? false)
                ? CommonImage(
                    imagePath: item.icon!,
                    width: 24.w,
                    height: 24.w,
                    fit: BoxFit.contain,
                    color: Theme.of(context).colorScheme.onSurface,
                  )
                : null,
            onTap: () {
              analytics.logEvent(
                AnalyticsEvent(
                  category: 'account',
                  action: 'profile_item_open_click',
                  name: item.slug ?? item.id ?? '',
                ),
              );
              final action = item.action;
              if (action == null) return;

              ref
                  .read(templateBHandlerProvider)
                  .executeAction(context, action, title: item.title);
            },
          ),
      CommonDrawerItem(
        title: 'settings'.tr,
        leading: Icon(Icons.settings_outlined, size: 24.w),
        onTap: () {
          analytics.logEvent(
            const AnalyticsEvent(
              category: 'account',
              action: 'settings_open_click',
              name: 'app_drawer',
            ),
          );
          context.pushNamed(
            AppRouteConstants.settings.name,
            extra: true, // hide Profile Settings — drawer has its own entry
          );
        },
      ),
      if (isLoggedIn)
        CommonDrawerItem(
          title: 'profile_settings'.tr,
          leading: Icon(Icons.person_outline, size: 24.w),
          onTap: () {
            analytics.logEvent(
              const AnalyticsEvent(
                category: 'account',
                action: 'profile_settings_open_click',
                name: 'app_drawer',
              ),
            );
            context.pushNamed(AppRouteConstants.profileSettings.name);
          },
        ),
    ],
    onLogout: isLoggedIn ? () => _handleLogout(context, ref) : null,
    onSignIn: isLoggedIn
        ? null
        : () => context.pushNamed(AppRouteConstants.signIn.name),
  );
}

void _handleLogout(BuildContext context, WidgetRef ref) {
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
