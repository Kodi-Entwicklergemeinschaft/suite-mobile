import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/routes/app_routes.dart';

// Languages this app ships translations for (see lib/localize_values/).
// The row list is driven by `profileState.enabledLanguages` from the backend
// (city/languages), limited to these codes. If the backend returns none of
// them (or the app runs in offline/demo mode), every language listed here is
// shown so the screen is never left empty.
const _languageNames = {'en': 'English', 'de': 'Deutsch'};

class SelectLanguageScreen extends BaseStatefulWidget {
  const SelectLanguageScreen({super.key});

  @override
  String get screenName => AppRouteConstants.changeLanguage.name;

  @override
  ConsumerState<SelectLanguageScreen> createState() =>
      _SelectLanguageScreenState();
}

class _SelectLanguageScreenState
    extends BaseStatefulWidgetState<SelectLanguageScreen> {
  // Fallback shown only until `profileControllerProvider.preferredLanguage`
  // resolves (or for a logged-out user, who has no persisted preference) —
  // once that's set it becomes the single source of truth for selection.
  late final String _deviceLanguageCode;

  @override
  void initState() {
    super.initState();
    _deviceLanguageCode = ref.read(localizationControllerProvider).languageCode;
    if (ref.read(profileControllerProvider).enabledLanguages.isEmpty) {
      final isLoggedIn = ref.read(authStateProvider);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(profileControllerProvider.notifier).loadCityLanguages();
        if (isLoggedIn) {
          ref.read(profileControllerProvider.notifier).loadLanguagePreference();
        }
      });
    }
  }

  Future<void> _selectLanguage(String code) async {
    final profileState = ref.read(profileControllerProvider);
    final currentCode = profileState.preferredLanguage ?? _deviceLanguageCode;
    if (currentCode == code || profileState.isChangingLanguage) return;

    ref.read(preferenceManagerProvider).saveString('locale', code);

    // Onboarding's CMS screens are fetched once and cached — reset so they
    // refetch under the new Accept-Language, or their text stays in
    // whatever locale was active at the first fetch.
    ref.read(onboarding_pkg.onboardingControllerProvider.notifier).reset();

    await Future.wait([
      ref.read(profileControllerProvider.notifier).updateLanguage(code),
      ref
          .read(onboarding_pkg.onboardingControllerProvider.notifier)
          .loadScreens(),
    ]);

    if (!mounted) return;
    ref
        .read(localizationControllerProvider.notifier)
        .changeLocale(Locale(code));

    await ref.read(bottomNavigationProvider.notifier).loadConfig();
    if (!mounted) return;
    ref.read(bottomNavigationProvider.notifier).refreshIndexedStack();

    ref.read(homeProvider.notifier).loadFAQ();
    ref.read(profileControllerProvider.notifier).getProfilePageConfig();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileState = ref.watch(profileControllerProvider);
    final selectedLanguageCode =
        profileState.preferredLanguage ?? _deviceLanguageCode;
    final supported = profileState.enabledLanguages
        .where(_languageNames.containsKey)
        .toList();
    final languages = supported.isNotEmpty
        ? supported
        : _languageNames.keys.toList();

    ref.listen(profileControllerProvider, (previous, next) {
      if (next.state == StateEnum.errorSnackBar &&
          previous?.message != next.message) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          AppSnackBar.showError(context, next.message ?? 'error'.tr);
        });
      }
    });

    return Scaffold(
      appBar: CommonAppBar(
        title: 'change_language'.tr,
        centerTitle: true,
        showBackButton: true,
      ),
      body: Stack(
        children: [
          if (profileState.isLoadingLanguages)
            Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          else
            ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              itemCount: languages.length,
              itemBuilder: (context, index) {
                final code = languages[index];
                final label = _languageNames[code] ?? code.toUpperCase();
                final isSelected = selectedLanguageCode == code;

                return Padding(
                  padding: EdgeInsets.only(top: 10.h),
                  child: Semantics(
                    button: true,
                    label: label,
                    selected: isSelected,
                    child: InkWell(
                      onTap: () => _selectLanguage(code),
                      borderRadius: BorderRadius.circular(8.r),
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          child: Row(
                            children: [
                              Radio<String>(
                                value: code,
                                groupValue: selectedLanguageCode,
                                onChanged: (value) {
                                  if (value != null) _selectLanguage(value);
                                },
                              ),
                              SizedBox(width: 8.w),
                              CommonText(
                                titleText: label,
                                textStyle: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w500,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (profileState.isChangingLanguage)
            Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}
