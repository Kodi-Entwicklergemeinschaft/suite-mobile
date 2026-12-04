import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;
import 'package:template_b/core/feature_flags.dart';
import 'package:template_b/feat/profile/presentation/widgets/menu_item_widget.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';
import 'package:template_b/feat/settings/state/settings_state.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:theme/theme.dart' show appThemeProvider;

class SettingsScreen extends BaseStatefulWidget {
  final bool showProfileSettings;

  const SettingsScreen({super.key, this.showProfileSettings = true});

  @override
  String get screenName => AppRouteConstants.settings.name;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends BaseStatefulWidgetState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _openedSettings = false;

  final _buildInfoTaps = BuildInfoTapCounter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(settingsControllerProvider.notifier).loadNotificationPrefs();
    });
  }

  @override
  void dispose() {
    _buildInfoTaps.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      if (_openedSettings) {
        _openedSettings = false;
        ref
            .read(settingsControllerProvider.notifier)
            .recheckDeviceNotificationPermission();
      } else {
        ref
            .read(settingsControllerProvider.notifier)
            .refreshDevicePermissionStatus();
      }
    }
  }

  Future<bool?> _showEnableNotificationsDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        final dialogBackgroundColor = dialogTheme.scaffoldBackgroundColor;
        final onDialogBackgroundColor = dialogTheme.colorScheme.onSurface;
        return AlertDialog(
          backgroundColor: dialogBackgroundColor,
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

  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(settingsControllerProvider);
    final isLoggedIn = ref.watch(authStateProvider);
    final effectiveNotificationToggleValue =
        isNotificationEnabled &&
        settingsState.deviceNotificationGranted &&
        settingsState.notificationsEnabled;

    final isLoadingPrefs =
        settingsState.isLoadingNotificationPrefs ||
        settingsState.isLoadingWasteCalendarNotificationPrefs;

    return Scaffold(
      appBar: CommonAppBar(
        title: 'settings'.tr,
        centerTitle: true,
        showBackButton: true,
        onBackPressed: () => context.pop(),
      ),
      // Same shape as AddListingScreen: while prefs are in flight the body
      // is *only* the spinner, so nothing behind it renders at all (rather
      // than an overlay laid over a built-but-stale list).
      body: isLoadingPrefs
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : _buildSettingsList(
              context,
              settingsState,
              isLoggedIn,
              effectiveNotificationToggleValue,
            ),
    );
  }

  Widget _buildSettingsList(
    BuildContext context,
    SettingsState settingsState,
    bool isLoggedIn,
    bool effectiveNotificationToggleValue,
  ) {
    return SingleChildScrollView(
      child: Column(
        children: [
          if (isNotificationEnabled)
            MenuItemWidget(
              title: 'notification'.tr,
              leading: Icon(Icons.notifications_outlined, size: 24.w),
              onTap: () {},
              trailing: settingsState.isSavingNotificationPrefs
                  ? _buildToggleLoadingIndicator()
                  : CommonSwitchToggle(
                      value: effectiveNotificationToggleValue,
                      onChanged: (value) async {
                        trackEvent(
                          AnalyticsEvent(
                            category: 'settings',
                            action: 'notifications_toggle',
                            name: value ? 'enabled' : 'disabled',
                          ),
                        );
                        final controller = ref.read(
                          settingsControllerProvider.notifier,
                        );
                        // Re-sync against the live OS permission before
                        // deciding — `settingsState` only reflects the last
                        // screen-open/app-resume check, which can be stale
                        // (e.g. the permission changed through a path the
                        // resume observer missed). Mirrors the same re-sync
                        // onboarding's push-notification tap handler does
                        // before branching.
                        await controller.refreshDevicePermissionStatus();
                        if (!mounted) return;
                        final freshState = ref.read(settingsControllerProvider);
                        if (!freshState.deviceNotificationGranted) {
                          if (freshState.deviceNotificationPermanentlyDenied ||
                              controller.askedThisSession) {
                            // permission_handler is the only source that knows
                            // the native OS dialog won't show again — route
                            // straight to our own confirm dialog + app Settings.
                            if (!context.mounted) return;
                            final shouldOpenSettings =
                                await _showEnableNotificationsDialog(context);
                            if (shouldOpenSettings != true || !mounted) return;
                            _openedSettings = true;
                            await openAppSettings();
                          } else {
                            // OS may still show its native prompt — let the
                            // controller try that first.
                            await controller.requestOrRedirectToSettings();
                          }
                        } else {
                          await controller.saveNotificationPrefs(
                            notificationsOverride:
                                !freshState.notificationsEnabled,
                          );
                        }
                      },
                    ),
            ),
          if (settingsState.isWasteCalendarNotificationAvailable)
            MenuItemWidget(
              title: 'waste_calendar_notification'.tr,
              leading: Icon(Icons.delete_outline, size: 24.w),
              onTap: () {},
              trailing: settingsState.isSavingWasteCalendarNotificationPrefs
                  ? _buildToggleLoadingIndicator()
                  : IgnorePointer(
                      // Forced off and non-interactive while the main
                      // notification toggle is off — mirrors
                      // effectiveNotificationToggleValue above.
                      ignoring: !effectiveNotificationToggleValue,
                      child: Opacity(
                        opacity: effectiveNotificationToggleValue ? 1 : 0.5,
                        child: CommonSwitchToggle(
                          value:
                              effectiveNotificationToggleValue &&
                              settingsState.wasteCalendarNotificationsEnabled,
                          onChanged: (value) async {
                            trackEvent(
                              AnalyticsEvent(
                                category: 'settings',
                                action: 'waste_calendar_notifications_toggle',
                                name: value ? 'enabled' : 'disabled',
                              ),
                            );
                            await ref
                                .read(settingsControllerProvider.notifier)
                                .saveWasteCalendarNotificationPrefs(value);
                          },
                        ),
                      ),
                    ),
            ),
          MenuItemWidget(
            title: 'dark_mode'.tr,
            leading: Icon(Icons.dark_mode_outlined, size: 24.w),
            onTap: () {},
            trailing: CommonSwitchToggle(
              value: settingsState.isDarkMode,
              onChanged: (value) async {
                await ref
                    .read(settingsControllerProvider.notifier)
                    .toggleDarkMode(value);
                trackEvent(
                  AnalyticsEvent(
                    category: 'settings',
                    action: 'dark_mode_toggle',
                    name: value ? 'enabled' : 'disabled',
                  ),
                );
              },
            ),
          ),
          if (ref.watch(appThemeProvider).enableLanguageChange)
            MenuItemWidget(
              title: 'change_language'.tr,
              leading: Icon(Icons.language, size: 24.w),
              onTap: () {
                trackEvent(
                  const AnalyticsEvent(
                    category: 'settings',
                    action: 'language_open_click',
                    name: 'settings_screen',
                  ),
                );
                context.pushNamed(AppRouteConstants.changeLanguage.name);
              },
            ),
          if (settingsState.isAnalyticsAvailable)
            MenuItemWidget(
              title: 'analytics_tracking'.tr,
              leading: Icon(Icons.analytics_outlined, size: 24.w),
              onTap: () {},
              trailing: CommonSwitchToggle(
                value: settingsState.isAnalyticsEnabled,
                onChanged: (value) async {
                  final controller = ref.read(
                    settingsControllerProvider.notifier,
                  );
                  final event = AnalyticsEvent(
                    category: 'settings',
                    action: 'analytics_tracking_toggle',
                    name: value ? 'enabled' : 'disabled',
                  );
                  // This toggle controls tracking itself, so ordering
                  // matters (unlike the other toggles above): the event
                  // must be logged while tracking is actually on, or it's
                  // dropped by the very gate it's describing. Turning on:
                  // apply first, so the service is enabled (or at least
                  // queued-and-flushed once ready) by the time we log it.
                  // Turning off: log first, while still enabled, then
                  // apply — otherwise this event would be dropped by the
                  // disabled state it's about to set.
                  if (value) {
                    await controller.toggleAnalytics(true);
                    trackEvent(event);
                  } else {
                    trackEvent(event);
                    await controller.toggleAnalytics(false);
                  }
                },
              ),
            ),
          if (widget.showProfileSettings && isLoggedIn)
            MenuItemWidget(
              title: 'profile_settings'.tr,
              leading: Icon(Icons.person_outline, size: 24.w),
              onTap: () {
                trackEvent(
                  AnalyticsEvent(
                    category: 'account',
                    action: 'profile_settings_open_click',
                    name: 'my_account_screen',
                  ),
                );
                context.pushNamed(AppRouteConstants.profileSettings.name);
              },
            ),
          MenuItemWidget(
            title: 'legal'.tr,
            leading: Icon(Icons.gavel_outlined, size: 24.w),
            onTap: () => context.pushNamed(AppRouteConstants.legal.name),
          ),
          MenuItemWidget(
            title: 'version'.tr,
            leading: Icon(Icons.info_outline, size: 24.w),
            onTap: () => _buildInfoTaps.tap(context),
            trailing: CommonText(
              titleText: settingsState.appVersion ?? '',
              textStyle: TextStyle(
                fontSize: 16.sp,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Shown in place of a toggle's switch while that toggle's own save call
  // (not the initial screen load) is in flight — sized to sit comfortably
  // in the same trailing slot a CommonSwitchToggle would occupy.
  Widget _buildToggleLoadingIndicator() {
    return SizedBox(
      width: 24.w,
      height: 24.w,
      child: const CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
