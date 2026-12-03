import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:locale/localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;
import 'package:template_c/core/constant/action_constant.dart';
import 'package:template_c/core/model/action_response_model.dart';
import 'package:template_c/core/feature_flags.dart';
import 'package:template_c/core/providers/auth_state_provider.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/feat/handler/template_c_handler.dart';
import 'package:template_c/feat/legal/constant/legal_type.dart';
import 'package:template_c/feat/legal/controller/legal_controller.dart';
import 'package:template_c/feat/legal/model/response/legal_response_model.dart';
import 'package:template_c/feat/location_selection/presentation/location_selection_params.dart';
import 'package:template_c/feat/interest/presentation/interest_selection_params.dart';
import 'package:template_c/router/route_constant.dart';

import 'package:theme/theme.dart';
import 'package:template_c/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/profile/controllers/faq_controller.dart';
import 'package:template_c/feat/profile/controllers/profile_controller.dart';
import 'package:template_c/feat/profile/state/profile_state.dart';
import 'package:template_c/feat/profile/presentation/settings_bottom_sheet.dart';
import 'package:template_c/feat/interest/presentation/interest_selection_screen.dart';

void showProfileBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (_) => const ProfileBottomSheet(),
  );
}

// Brand colors not present in AppColors model
const _kAvatarBlue = Color(0xFFD0E5FB);

class ProfileBottomSheet extends BaseStatefulWidget {
  const ProfileBottomSheet({super.key});

  @override
  ConsumerState<ProfileBottomSheet> createState() => _ProfileBottomSheetState();
}

class _ProfileBottomSheetState
    extends BaseStatefulWidgetState<ProfileBottomSheet>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(profileControllerProvider.notifier).getVersionName();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(profileControllerProvider.notifier).getProfile();
      ref.read(profileControllerProvider.notifier).loadNotificationStatus();
    }
  }

  _executeAction(LegalType legalType, String title) {
    final state = ref.read(legalControllerProvider);

    final legalData = state.legalResponseModel?.data?.firstWhere(
      (element) => element.key == legalType.name,
      orElse: () => LegalData(),
    );
    if (legalData?.action != null) {
      ref
          .read(templateCHandlerProvider)
          .executeAction(context, legalData!.action!, title: title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileControllerProvider);
    final controller = ref.read(profileControllerProvider.notifier);
    ref.watch(faqProvider);
    ref.watch(legalControllerProvider);
    final appColors = ref.watch(appThemeProvider).colors;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textColor = appColors.getTextColor(isDark);
    final subTextColor = theme.colorScheme.onSurfaceVariant;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final dividerColor =
        Theme.of(context).dividerTheme.color ?? Theme.of(context).dividerColor;
    final primaryColor = appColors.primary;
    final errorColor = appColors.error;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(36),
          topRight: Radius.circular(36),
        ),
      ),
      child: Column(
        children: [
          CommonBottomSheetHeader(
            showBackButton: false,
            title: 'profile'.tr,
            onClose: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              // padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              padding: EdgeInsets.fromLTRB(24, 12, 24, 0),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileCard(
                    context,
                    profile,
                    textColor,
                    subTextColor,
                    surfaceColor,
                    dividerColor,
                    primaryColor,
                    profile.isGuestUser,
                  ),
                  SizedBox(height: 18.h),
                  _buildInterestsAndLocationRow(
                    surfaceColor,
                    dividerColor,
                    textColor,
                    context,
                    ref,
                    isDark,
                  ),
                  SizedBox(height: 48.h),
                  _buildSettingsSections(
                    context,
                    profile,
                    controller,
                    ref,
                    textColor,
                    dividerColor,
                    primaryColor,
                    errorColor,
                    profile.version,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Profile Card ──────────────────────────────────────────────────────────

  Widget _buildProfileCard(
    BuildContext context,
    ProfileState profile,
    Color textColor,
    Color subTextColor,
    Color surfaceColor,
    Color dividerColor,
    Color primaryColor,
    bool isGuest,
  ) {
    return Container(
      padding: EdgeInsets.all(8.w),
      decoration: BoxDecoration(
        // color: surfaceColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildAvatar(
                profile.data?.avatarUrl,
                textColor,
                context,
                isGuest,
              ),
              SizedBox(width: 18.w),
              _buildUserInfo(
                profile.data?.firstName,
                profile.data?.lastName,
                profile.data?.email,
                textColor,
                subTextColor,
                profile.isGuestUser,
              ),
            ],
          ),
          if (ref.watch(isFavouritesEnabledProvider)) ...[
            SizedBox(height: 24.h),
            _buildStatsRow(
              context,
              profile.data?.events,
              profile.data?.organizer,
              textColor,
              subTextColor,
              dividerColor,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(
    String? avatarUrl,
    Color textColor,
    BuildContext context,
    bool isGuest,
  ) {
    return GestureDetector(
      onTap: isGuest
          ? null
          : () {
              context.pushNamed(RouteConstant.editProfile.name);
            },
      child: Container(
        width: 76.w,
        height: 76.h,
        decoration: const BoxDecoration(
          color: _kAvatarBlue,
          shape: BoxShape.circle,
        ),
        child: avatarUrl != null
            ? ClipOval(
                child: Image.network(
                  avatarUrl,
                  fit: BoxFit.cover,
                  width: 76.w,
                  height: 76.h,
                  errorBuilder: (_, _, _) =>
                      _addPhotoPlaceholder(textColor, isGuest),
                ),
              )
            : _addPhotoPlaceholder(textColor, isGuest),
      ),
    );
  }

  Widget _addPhotoPlaceholder(Color textColor, bool isGuest) {
    if (isGuest) {
      return Center(
        child: CommonText(
          titleText: 'G',
          textStyle: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w600,
            color: textColor,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset(
          'assets/svg/camera_icon.svg',
          width: 20.sp,
          height: 20.sp,
          colorFilter: ColorFilter.mode(textColor, BlendMode.srcIn),
        ),
        SizedBox(height: 2.h),
        CommonText(
          titleText: 'add'.tr,
          textStyle: TextStyle(
            fontSize: 8.sp,
            fontWeight: FontWeight.w600,
            color: textColor,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfo(
    String? firstName,
    String? lastName,
    String? email,
    Color textColor,
    Color subTextColor,
    bool isGuest,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommonText(
            titleText: isGuest
                ? 'profile_guest_user_name'.tr
                : ((firstName ?? '').isNotEmpty && (lastName ?? '').isNotEmpty)
                ? "$firstName $lastName"
                : "- -",
            textStyle: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w500,
              color: textColor,
              height: 1,
              letterSpacing: 0,
            ),
          ),
          if (!isGuest) ...[
            SizedBox(height: 2.h),
            CommonText(
              titleText: email ?? "-",
              textStyle: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
                color: subTextColor,
                letterSpacing: 0.24,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Favourites is a CMS-toggled feature (clientSettings.favourites.enable).
  // The caller only renders this whole row — favourites entry point, Events
  // count, and Organizer count — when the tenant has it enabled.
  Widget _buildStatsRow(
    BuildContext context,
    int? events,
    int? organizer,
    Color textColor,
    Color subTextColor,
    Color dividerColor,
  ) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              // Switch to the favourites tab only when the bottom bar is the
              // visible screen; over a pushed screen the switch would happen
              // out of sight, so open the favourites screen as before.
              final matches = GoRouter.of(
                context,
              ).routerDelegate.currentConfiguration.matches;
              final topRoute = matches.isEmpty ? null : matches.last.route;
              final onBottomNav =
                  topRoute is GoRoute &&
                  topRoute.name == RouteConstant.bottomNav.name;

              Navigator.of(context).pop();
              final switched =
                  onBottomNav &&
                  ref
                      .read(bottomNavigationControllerProvider.notifier)
                      .selectTabByTarget(RouteConstant.fav.name);
              if (!switched) context.pushNamed(RouteConstant.fav.name);
            },
            child: Container(
              height: 42.h,
              decoration: BoxDecoration(
                color: context.templateColors.buttonLink,
                borderRadius: BorderRadius.circular(100.r),
                border: Border.all(color: dividerColor),
              ),
              child: Center(
                child: CommonText(
                  titleText: 'favorites'.tr,
                  textStyle: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 24.w),
        _buildStatItem(events ?? 0, 'Events', textColor, subTextColor),
        SizedBox(width: 18.w),
        Container(width: 1, height: 32.h, color: dividerColor),
        SizedBox(width: 18.w),
        _buildStatItem(organizer ?? 0, 'organizer'.tr, textColor, subTextColor),
      ],
    );
  }

  Widget _buildStatItem(
    int count,
    String label,
    Color textColor,
    Color subTextColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonText(
          titleText: count.toString(),
          textStyle: TextStyle(
            fontSize: 17.sp,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        CommonText(
          titleText: label,
          textStyle: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w400,
            color: subTextColor,
            letterSpacing: 0.24,
          ),
        ),
      ],
    );
  }

  // // ─── Interests & Location ──────────────────────────────────────────────────

  Widget _buildInterestsAndLocationRow(
    Color surfaceColor,
    Color dividerColor,
    Color textColor,
    BuildContext context,
    WidgetRef ref,
    bool isDark,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildInterestsCard(
            surfaceColor,
            dividerColor,
            textColor,
            context,
            isDark,
          ),
        ),
        SizedBox(width: 18.w),
        Expanded(
          child: _buildLocationCard(
            surfaceColor,
            dividerColor,
            textColor,
            context,
            ref,
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildInterestsCard(
    Color surfaceColor,
    Color dividerColor,
    Color textColor,
    BuildContext context,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: () {
        showInterestBottomSheet(
          context,
          interestSelectionParams: InterestSelectionParams(
            isSkip: false,
            onConfirm: (context) {
              if (context.mounted) {
                // Navigator.of(context).pop();
                ref.invalidate(homeControllerProvider);
                ref
                    .read(homeControllerProvider.notifier)
                    .refreshAfterLocationOrInterestChange();
              }
            },
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: dividerColor),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              offset: Offset(0, 8),
              blurRadius: 54,
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              height: 100.h,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(
                  color: context.templateColors.boxInBox,
                  width: 5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    offset: Offset(0, 1.73),
                    blurRadius: 10.4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: Image.asset(
                  isDark
                      ? 'assets/images/interest_dark.png'
                      : 'assets/images/interest_light.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            _buildPillButton(context, 'interests'.tr, dividerColor, textColor),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(
    Color surfaceColor,
    Color dividerColor,
    Color textColor,
    BuildContext context,
    WidgetRef ref,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: () {
        context.pushNamed(
          RouteConstant.locationSelection.name,
          extra: LocationSelectionParams(
            onConfirm: (context) {
              ref
                  .read(homeControllerProvider.notifier)
                  .refreshAfterLocationOrInterestChange();
              if (context.mounted) {
                // Close screen + profile sheet and then ensure bottom nav is shown.
                Navigator.of(context).pop();
                Navigator.of(context).pop();
                context.goNamed(RouteConstant.bottomNav.name);
              }
            },
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: dividerColor),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              offset: Offset(0, 8),
              blurRadius: 54,
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              height: 100.h,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(
                  color: context.templateColors.boxInBox,
                  width: 5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    offset: Offset(0, 1.73),
                    blurRadius: 10.4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: Image.asset(
                  isDark
                      ? 'assets/images/location_dark.png'
                      : 'assets/images/location_light.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            _buildPillButton(
              context,
              'your_location'.tr,
              dividerColor,
              textColor,
            ),
          ],
        ),
      ),
    );
  }

  /// Pill-shaped label button used inside the Interests and Location cards.
  Widget _buildPillButton(
    BuildContext context,
    String label,
    Color dividerColor,
    Color textColor,
  ) {
    return Container(
      height: 36.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.templateColors.buttonLink,
        borderRadius: BorderRadius.circular(100.r),
        border: Border.all(color: dividerColor),
      ),
      child: Center(
        child: CommonText(
          titleText: label,
          textStyle: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }

  // // ─── Settings list ─────────────────────────────────────────────────────────

  Future<bool?> _showEnableNotificationsDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        final onDialogBackgroundColor = dialogTheme.colorScheme.onSurface;
        return AlertDialog(
          title: CommonText(
            titleText: 'onboarding_push_notification_dialog_title'.tr,
            textStyle: dialogTheme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: onDialogBackgroundColor,
            ),
          ),
          content: CommonText(
            titleText: 'onboarding_push_notification_dialog_body'.tr,
            textStyle: dialogTheme.textTheme.bodyMedium?.copyWith(
              color: onDialogBackgroundColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: CommonText(
                titleText: 'onboarding_push_notification_dialog_cancel'.tr,
                textStyle: TextStyle(
                  color: onDialogBackgroundColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: CommonText(
                titleText: 'onboarding_push_notification_dialog_confirm'.tr,
                textStyle: TextStyle(
                  color: onDialogBackgroundColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSettingsSections(
    BuildContext context,
    ProfileState profile,
    ProfileController controller,
    WidgetRef ref,
    Color textColor,
    Color dividerColor,
    Color primaryColor,
    Color errorColor,
    String version,
  ) {
    // The FAQ row is shown only when the backend sends a usable FAQ action;
    // without one the row would be a dead tap.
    final faqAction = ref.watch(faqProvider)?.action;
    final showFaq = isUsableFaqAction(faqAction);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Notifications toggle row
        if (isNotificationEnabled) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: CommonMenuRow(
              iconWidget: SvgPicture.asset(
                'assets/svg/notification_bell_icon.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: ColorFilter.mode(textColor, BlendMode.srcIn),
              ),
              label: 'notifications'.tr,
              trailing: CommonSwitchToggle(
                value:
                    profile.deviceNotificationGranted &&
                    profile.notificationsEnabled,
                onChanged: (_) async {
                  if (!profile.deviceNotificationGranted) {
                    if (profile.deviceNotificationPermanentlyDenied) {
                      final shouldOpenSettings =
                          await _showEnableNotificationsDialog(context);
                      if (shouldOpenSettings != true || !context.mounted) {
                        return;
                      }
                      await openAppSettings();
                    } else {
                      await controller.requestOrRedirectToSettings();
                    }
                  } else {
                    await controller.saveNotificationPrefs(
                      notificationsOverride: !profile.notificationsEnabled,
                    );
                  }
                },
                activeColor: primaryColor,
              ),
            ),
          ),

          SizedBox(height: 36.h),
          Divider(color: dividerColor, height: 1, thickness: 1),
          SizedBox(height: 36.h),
        ],

        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Column(
            children: [
              CommonMenuRow(
                iconWidget: SvgPicture.asset(
                  'assets/svg/settings_icon.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: ColorFilter.mode(
                    textColor, // match your theme
                    BlendMode.srcIn,
                  ),
                ),
                label: 'settings'.tr,
                onTap: () => showSettingsBottomSheet(context),
              ),
              if (showFaq) ...[
                SizedBox(height: 32.h),
                CommonMenuRow(
                  iconWidget: SvgPicture.asset(
                    'assets/svg/faq_icon.svg',
                    width: 20.sp,
                    height: 20.sp,
                    colorFilter: ColorFilter.mode(
                      textColor, // match your theme
                      BlendMode.srcIn,
                    ),
                  ),
                  label: 'faq'.tr,
                  onTap: () => ref
                      .read(templateCHandlerProvider)
                      .executeAction(context, faqAction!, title: 'faq'.tr),
                ),
              ],
              SizedBox(height: 32.h),
              CommonMenuRow(
                iconWidget: SvgPicture.asset(
                  'assets/svg/privacy_icon.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: ColorFilter.mode(
                    textColor, // match your theme
                    BlendMode.srcIn,
                  ),
                ),
                label: 'privacy'.tr,
                onTap: () async {
                  _executeAction(LegalType.privacyPolicy, 'privacy_policy'.tr);
                },
              ),
              for (final item in profile.profilePageItems)
                if (item.action?.config?.requireLogin != true ||
                    ref.watch(authStateProvider)) ...[
                  SizedBox(height: 32.h),
                  CommonMenuRow(
                    iconWidget: (item.icon?.isNotEmpty ?? false)
                        ? CommonImage(
                            imagePath: item.icon!,
                            width: 20.sp,
                            height: 20.sp,
                            color: textColor,
                          )
                        : Icon(
                            Icons.chevron_right,
                            size: 20.sp,
                            color: textColor,
                          ),
                    label: item.title ?? '',
                    onTap: () {
                      final action = item.action;
                      if (action != null) {
                        ref
                            .read(templateCHandlerProvider)
                            .executeAction(context, action, title: item.title);
                      }
                    },
                  ),
                ],
            ],
          ),
        ),
        SizedBox(height: 36.h),
        Divider(color: dividerColor, height: 1, thickness: 1),
        SizedBox(height: 36.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Column(
            children: [
              CommonMenuRow(
                iconWidget: SvgPicture.asset(
                  'assets/svg/box_arrow_up.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: ColorFilter.mode(
                    textColor, // match your theme
                    BlendMode.srcIn,
                  ),
                ),
                label: 'share_app'.tr,
                onTap: () => shareApp(context: context),
              ),
              SizedBox(height: 32.h),
              CommonMenuRow(
                iconWidget: SvgPicture.asset(
                  'assets/svg/legal_icon.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: ColorFilter.mode(
                    textColor, // match your theme
                    BlendMode.srcIn,
                  ),
                ),
                label: 'legal'.tr,
                onTap: () {
                  context.pushNamed(RouteConstant.legal.name);
                },
              ),
              SizedBox(height: 32.h),
              // Logout — no icon, no chevron, red text
              if (profile.isGuestUser == false)
                GestureDetector(
                  onTap: controller.logout,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: double.infinity,
                    child: CommonText(
                      titleText: 'log_out'.tr,
                      textStyle: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w500,
                        color: TemplateCColors.buttonRed,
                      ),
                    ),
                  ),
                ),
              if (profile.isGuestUser == true)
                GestureDetector(
                  onTap: () {
                    context.pop();
                    context.pushNamed(RouteConstant.signin.name);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: double.infinity,
                    child: CommonText(
                      titleText: 'auth_signin_title'.tr,
                      textStyle: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w500,
                        color: errorColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 36.h),
        Divider(color: dividerColor, height: 1, thickness: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 36, 36, 36),
          child: Align(
            alignment: Alignment.centerLeft,
            child: BuildInfoTapDetector(
              child: CommonText(
                titleText: '${'version'.tr} ${version}',
                textStyle: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Whether the FAQ action from `GET /api/support/faq` can actually open
/// something: it needs a type, and link actions also need a URL. Without a
/// usable action the profile sheet hides the FAQ row instead of showing a
/// row that does nothing when tapped.
bool isUsableFaqAction(ActionResponseModel? action) {
  final type = action?.type?.trim() ?? '';
  if (type.isEmpty) return false;
  final isLink =
      type == ActionConstant.urlWebview.name ||
      type == ActionConstant.urlBrowser.name;
  if (!isLink) return true;
  return action?.config?.url?.trim().isNotEmpty == true;
}
