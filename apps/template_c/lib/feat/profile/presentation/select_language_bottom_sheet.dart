import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/common_enums.dart';
import 'package:template_c/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_c/feat/profile/controllers/profile_controller.dart';
import 'package:template_c/feat/profile/state/profile_state.dart';
import 'package:theme/theme.dart';

// Languages this app ships translations for (see lib/loacalize_value/).
// The row list is driven by `profileState.enabledLanguages` from the backend
// (city/languages), limited to these codes. If the backend returns none of
// them (or the app runs in offline/demo mode), every language listed here is
// shown so the screen is never left empty.
const _languageNames = {'en': 'English', 'de': 'Deutsch'};

void showSelectLanguageBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (_) => const SelectLanguageBottomSheet(),
  );
}

class SelectLanguageBottomSheet extends BaseStatefulWidget {
  const SelectLanguageBottomSheet({super.key});

  @override
  ConsumerState<SelectLanguageBottomSheet> createState() =>
      _SelectLanguageBottomSheetState();
}

class _SelectLanguageBottomSheetState
    extends BaseStatefulWidgetState<SelectLanguageBottomSheet> {
  // Fallback until `profileControllerProvider.preferredLanguage` resolves or
  // for a guest user who has no persisted preference.
  late final String _deviceLanguageCode;

  @override
  void initState() {
    super.initState();
    _deviceLanguageCode = ref.read(localizationControllerProvider).languageCode;

    if (ref.read(profileControllerProvider).enabledLanguages.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(profileControllerProvider.notifier).loadCityLanguages();
        ref.read(profileControllerProvider.notifier).loadLanguagePreference();
      });
    }
  }

  Future<void> _selectLanguage(String code) async {
    final profileState = ref.read(profileControllerProvider);
    final currentCode = profileState.preferredLanguage ?? _deviceLanguageCode;
    if (currentCode == code || profileState.isChangingLanguage) return;

    ref.read(preferenceManagerProvider).saveString('locale', code);

    await ref.read(profileControllerProvider.notifier).updateLanguage(code);

    if (!mounted) return;
    ref
        .read(localizationControllerProvider.notifier)
        .changeLocale(Locale(code));

    await ref
        .read(bottomNavigationControllerProvider.notifier)
        .getBottomConfig();
    if (!mounted) return;
    ref.read(bottomNavigationControllerProvider.notifier).refreshIndexedStack();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = ref.watch(appThemeProvider).colors;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = appColors.getTextColor(isDark);
    final surfaceColor = theme.colorScheme.surface;

    final profileState = ref.watch(profileControllerProvider);
    final selectedCode = profileState.preferredLanguage ?? _deviceLanguageCode;
    final supported = profileState.enabledLanguages
        .where(_languageNames.containsKey)
        .toList();
    final languages = supported.isNotEmpty
        ? supported
        : _languageNames.keys.toList();

    ref.listen<ProfileState>(profileControllerProvider, (previous, next) {
      if (next.state == StateEnum.errorSnackBar &&
          previous?.message != next.message) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          AppSnackBar.showError(context, next.message ?? 'error'.tr);
        });
      }
    });

    return SafeArea(
      top: false,
      child: Container(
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
              title: 'change_language'.tr,
              showBackButton: true,
              onBack: () => Navigator.of(context, rootNavigator: true).pop(),
              onClose: () => Navigator.of(context, rootNavigator: true).pop(),
            ),
            Expanded(
              child: Stack(
                children: [
                  if (profileState.isLoadingLanguages)
                    Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                      ),
                    )
                  else
                    ListView.builder(
                      padding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 8.h,
                      ),
                      itemCount: languages.length,
                      itemBuilder: (context, index) {
                        final code = languages[index];
                        final label =
                            _languageNames[code] ?? code.toUpperCase();
                        final isSelected = selectedCode == code;

                        return Padding(
                          padding: EdgeInsets.only(top: 8.h),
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
                                        groupValue: selectedCode,
                                        activeColor: theme.colorScheme.primary,
                                        onChanged: (value) {
                                          if (value != null) {
                                            _selectLanguage(value);
                                          }
                                        },
                                      ),
                                      SizedBox(width: 8.w),
                                      CommonText(
                                        titleText: label,
                                        textStyle: TextStyle(
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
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
            ),
          ],
        ),
      ),
    );
  }
}
