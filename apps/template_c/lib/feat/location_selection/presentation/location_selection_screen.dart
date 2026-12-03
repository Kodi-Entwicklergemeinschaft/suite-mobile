import 'dart:math' as math;
import 'dart:ui';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/core/widgets/template_c_loader.dart';
import 'package:template_c/feat/location_onboarding/controller/location_onboarding_controller.dart';
import 'package:template_c/feat/location_onboarding/data/model/response_model/location_response_model.dart';
import 'package:template_c/feat/location_onboarding/presentation/shared/current_location_button.dart';
import 'package:template_c/feat/location_onboarding/presentation/shared/location_actions.dart';
import 'package:template_c/feat/location_onboarding/state/location_onboarding_state.dart';
import 'package:template_c/feat/location_selection/presentation/location_selection_params.dart';
import 'package:template_c/feat/open_street_map/controller/map_with_radius_controller.dart';
import 'package:template_c/feat/open_street_map/params/map_with_radius_params.dart';
import 'package:template_c/feat/open_street_map/presentation/location_drop_down.dart';
import 'package:template_c/feat/open_street_map/presentation/map_with_radius.dart';

/// Regular "select location" screen (landing page, profile, search filter).
/// Supports light and dark mode. The intro journey has its own
/// light-only screen: `LocationOnboardingScreen`.
class LocationSelectionScreen extends BaseStatefulWidget {
  final LocationSelectionParams params;

  const LocationSelectionScreen({required this.params, super.key});

  @override
  ConsumerState<LocationSelectionScreen> createState() =>
      _LocationSelectionScreenState();
}

class _LocationSelectionScreenState
    extends BaseStatefulWidgetState<LocationSelectionScreen> {
  static const double _confirmBarTopPadding = 12;
  static const double _confirmButtonHeight = 46;

  final TextEditingController locationController = TextEditingController();
  final FocusNode locationFocusNode = FocusNode();
  late AppPreferenceManager _preferences;

  @override
  void initState() {
    _preferences = ref.read(preferenceManagerProvider);
    locationController.text = initialLocationText(_preferences);
    super.initState();
  }

  @override
  void dispose() {
    locationController.dispose();
    locationFocusNode.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LocationOnboardingState>(locationOnboardingControllerProvider, (
      previous,
      next,
    ) {
      if (next.stateConstant == StateConstant.error) {
        _dismissKeyboard();
        AppSnackBar.showError(context, next.errorMessage ?? 'error'.tr);
      }
    });

    final locationState = ref.watch(locationOnboardingControllerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark
        ? TemplateCColors.textAndIconWhite
        : TemplateCColors.textDark;
    final strokeColor = context.templateColors.stroke;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final confirmBarBottomPadding = math.max(12.0, bottomInset);
    final confirmBarHeight =
        _confirmBarTopPadding +
        _confirmButtonHeight.h +
        confirmBarBottomPadding;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        body: GestureDetector(
          onTap: _dismissKeyboard,
          child: Stack(
            children: [
              Column(
                children: [
                  _buildHeader(locationState, isDark, textColor, strokeColor),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 12.h,
                    ),
                    child: _buildSearchField(
                      locationState,
                      isDark,
                      textColor,
                      strokeColor,
                    ),
                  ),
                  // Map runs behind the translucent confirm bar.
                  Expanded(
                    child: OpenStreetMapWithRadius(
                      mapWithRadiusParams: MapWithRadiusParams(
                        userName: mapMarkerUserName(_preferences),
                        height: double.infinity,
                        width: double.infinity,
                        borderRadius: 0,
                        selectedLatLong: selectedLatLngOrDefault(
                          locationState.selectedLocation,
                          _preferences,
                        ),
                        initialRadiusKm: initialRadiusKm(_preferences),
                        onRadiusChanged: (km) {},
                        radiusCardMargin: EdgeInsets.fromLTRB(
                          18.w,
                          0,
                          18.w,
                          confirmBarHeight + 18.h,
                        ),
                        radiusCardPadding: EdgeInsets.fromLTRB(
                          24.w,
                          24.h,
                          24.w,
                          26.h,
                        ),
                        // 36 to the track; the 24-high slider centres its
                        // 4-high track, so 10 of that is inside the slider.
                        radiusCardSpacing: 26.h,
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildConfirmBar(
                  locationState,
                  isDark,
                  strokeColor,
                  confirmBarBottomPadding,
                ),
              ),
              if (locationState.isSubmitting)
                const Positioned.fill(
                  child: AbsorbPointer(
                    absorbing: true,
                    child: TemplateCLoader(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    LocationOnboardingState locationState,
    bool isDark,
    Color textColor,
    Color strokeColor,
  ) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(bottom: BorderSide(color: strokeColor)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 16.h),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'back_button_label'.tr,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (context.canPop()) context.pop();
                      },
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: SvgPicture.asset(
                          'assets/icons/chevron_down.svg',
                          width: 24.r,
                          height: 24.r,
                          colorFilter: ColorFilter.mode(
                            textColor,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  CurrentLocationButton(
                    isLoading: locationState.isFetchingCurrentLocation,
                    onTap: () => useCurrentLocation(context, ref),
                    size: 32,
                    iconSize: 16,
                    showShadow: false,
                    backgroundColor: isDark
                        ? _brandTint(theme)
                        : TemplateCColors.textDark,
                    iconColor: isDark
                        ? TemplateCColors.darkModeChipBg
                        : TemplateCColors.textAndIconWhite,
                  ),
                ],
              ),
              // Centred title, kept clear of the back and location buttons.
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 44.w),
                child: CommonText(
                  titleText: 'location_selection_title'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  textStyle: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(
    LocationOnboardingState locationState,
    bool isDark,
    Color textColor,
    Color strokeColor,
  ) {
    return LocationDropDown<LocationItemModel>(
      value: locationState.selectedLocation,
      items: locationState.locations,
      isLoading: locationState.stateConstant == StateConstant.loading,
      onQueryChanged: (query) => onLocationQueryChanged(ref, query),
      onSelected: (selection) {
        ref
            .read(locationOnboardingControllerProvider.notifier)
            .selectLocation(selection);
        locationFocusNode.unfocus();
      },
      controller: locationController,
      focusNode: locationFocusNode,
      itemLabelBuilder: (item) => item.displayName ?? item.name ?? '',
      hintText: 'choose_your_location'.tr,
      fieldHorizontalPadding: 16.w,
      iconSpacing: 12.w,
      prefixIcon: SvgPicture.asset(
        'assets/svg/search.svg',
        width: 18.r,
        height: 18.r,
        colorFilter: ColorFilter.mode(textColor, BlendMode.srcIn),
      ),
      fieldDecoration: BoxDecoration(
        color: isDark
            ? TemplateCColors.darkModeCardBg
            : TemplateCColors.lightModeCardBg,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: strokeColor),
      ),
    );
  }

  Widget _buildConfirmBar(
    LocationOnboardingState locationState,
    bool isDark,
    Color strokeColor,
    double bottomPadding,
  ) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            24.w,
            _confirmBarTopPadding,
            24.w,
            bottomPadding,
          ),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).scaffoldBackgroundColor.withValues(alpha: .8),
            border: Border(top: BorderSide(color: strokeColor)),
          ),
          child: IgnorePointer(
            ignoring: locationState.isSubmitting,
            child: AppButton(
              "confirm_location".tr,
              width: double.infinity,
              height: _confirmButtonHeight.h,
              borderRadius: 100.r,
              onPressed: () async {
                if (!locationState.isSubmitting) {
                  _onLocationConfirmed(context);
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Light tint of the brand colour (#D0E5FB in the design).
  Color _brandTint(ThemeData theme) =>
      Color.lerp(theme.colorScheme.primary, Colors.white, .8)!;

  void _onLocationConfirmed(BuildContext context) async {
    if (widget.params.isSearchFilter) {
      final locationState = ref.read(locationOnboardingControllerProvider);
      final selected = locationState.selectedLocation;
      final radiusKm = ref.read(mapWithRadiusProvider).radiusKm;

      final lat = double.tryParse(
        selected?.lat ?? _preferences.getDouble(StorageKeys.lat).toString(),
      );
      final lon = double.tryParse(
        selected?.lon ?? _preferences.getDouble(StorageKeys.long).toString(),
      );
      final name =
          selected?.shortLocalityName ??
          _preferences.getStringOrEmpty(StorageKeys.selectedLocation);

      if (lat != null && lon != null && context.mounted) {
        context.pop((lat, lon, radiusKm, name));
      }
      return;
    }

    final success = await saveLocationPreference(ref, _preferences);
    if (success && context.mounted) {
      AppSnackBar.showSuccess(context, 'location_saved_successfully'.tr);
      final onConfirm = widget.params.onConfirm;
      if (onConfirm != null) {
        onConfirm(context);
      } else {
        context.pop();
      }
    }
  }
}
