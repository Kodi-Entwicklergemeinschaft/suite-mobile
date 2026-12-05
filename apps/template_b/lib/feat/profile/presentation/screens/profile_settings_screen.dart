import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/dashbboard/controller/dashboard_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import '../widgets/menu_item_widget.dart';
import '../../controller/delete_account_controller.dart';

class ProfileSettingsScreen extends BaseStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  String get screenName => AppRouteConstants.profileSettings.name;

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState
    extends BaseStatefulWidgetState<ProfileSettingsScreen> {
  final _loader = LoadingDialog();

  void _showDeleteConfirmDialog(BuildContext context) {
    final userId = ref.read(profileControllerProvider).data?.id;
    CommonSheet.showConfirmation(
      context,
      title: 'delete_account'.tr,
      content: 'delete_account_confirm'.tr,
      cancelButtonText: 'cancel'.tr,
      onConfirm: () {
        ref
            .read(deleteAccountControllerProvider.notifier)
            .deleteAccount(userId: userId);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = ref.watch(authStateProvider);

    ref.listen(deleteAccountControllerProvider, (previous, next) {
      next.isLoading ? _loader.show(context) : _loader.hide();

      if (previous?.isSuccess != true && next.isSuccess) {
        AppSnackBar.showSuccess(context, 'delete_account_success'.tr);
        if (!context.mounted) return;
        context.goNamed(AppRouteConstants.splash.name);
        ref.read(bottomNavigationProvider.notifier).setSelectedIndex(0);
      } else if (next.error != null && previous?.error != next.error) {
        AppSnackBar.showError(context, next.error!.tr);
      }
    });

    return Scaffold(
      appBar: CommonAppBar(
        title: 'profile_settings'.tr,
        centerTitle: true,
        showBackButton: true,
        onBackPressed: () => context.pop(),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            MenuItemWidget(
              title: 'edit_profile'.tr,
              leading: Icon(Icons.edit_outlined, size: 24.w),
              onTap: () {
                trackEvent(
                  AnalyticsEvent(
                    category: 'settings',
                    action: 'edit_profile_open_click',
                    name: 'profile_settings_screen',
                  ),
                );
                context.pushNamed(AppRouteConstants.editProfile.name);
              },
            ),
            MenuItemWidget(
              title: 'change_password'.tr,
              leading: Icon(Icons.lock_outline, size: 24.w),
              onTap: () {
                trackEvent(
                  AnalyticsEvent(
                    category: 'settings',
                    action: 'change_password_open_click',
                    name: 'profile_settings_screen',
                  ),
                );
                context.pushNamed(AppRouteConstants.changePassword.name);
              },
            ),
            if (isLoggedIn)
              MenuItemWidget(
                title: 'change_email'.tr,
                leading: Icon(Icons.email_outlined, size: 24.w),
                onTap: () {
                  trackEvent(
                    AnalyticsEvent(
                      category: 'settings',
                      action: 'change_email_open_click',
                      name: 'profile_settings_screen',
                    ),
                  );
                  context.pushNamed(AppRouteConstants.changeEmail.name);
                },
              ),
            MenuItemWidget(
              title: 'delete_account'.tr,
              leading: Icon(
                Icons.delete_forever_outlined,
                size: 24.w,
                color: Theme.of(context).colorScheme.error,
              ),
              color: Theme.of(context).colorScheme.error,
              onTap: () {
                trackEvent(
                  AnalyticsEvent(
                    category: 'settings',
                    action: 'delete_account_click',
                    name: 'profile_settings_screen',
                  ),
                );
                _showDeleteConfirmDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
