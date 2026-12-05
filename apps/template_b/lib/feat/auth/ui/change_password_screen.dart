import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/change_password_controller.dart';
import 'package:template_b/feat/auth/state/change_password_state.dart';
import 'package:template_b/core/utils/validation_helper.dart';
import 'package:template_b/routes/app_routes.dart';

class ChangePasswordScreen extends BaseStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  String get screenName => AppRouteConstants.changePassword.name;

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends BaseStatefulWidgetState<ChangePasswordScreen> {
  late TextEditingController currentPasswordController;
  late TextEditingController newPasswordController;
  late TextEditingController confirmPasswordController;
  late GlobalKey<FormState> _formKey;
  final _loader = LoadingDialog();

  final _currentPasswordFocus = FocusNode();
  final _newPasswordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    currentPasswordController = TextEditingController();
    newPasswordController = TextEditingController();
    confirmPasswordController = TextEditingController();
    _formKey = GlobalKey<FormState>();
  }

  void handleSubmit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    trackEvent(
      AnalyticsEvent(
        category: 'auth',
        action: 'change_password_click',
        name: 'change_password_screen',
      ),
    );
    ref
        .read(changePasswordControllerProvider.notifier)
        .submitPasswordChange(
          // Current stays trimmed: stored template_b passwords never have
          // outer spaces, so this forgives an accidental trailing space.
          // New is sent as typed: its rules already reject any whitespace.
          currentPassword: currentPasswordController.text.trim(),
          newPassword: newPasswordController.text,
          onSuccess: () {
            trackEvent(
              AnalyticsEvent(
                category: 'auth',
                action: 'change_password_success',
                name: 'change_password_screen',
              ),
            );
            context.goNamed(AppRouteConstants.splash.name);
          },
        );
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    _currentPasswordFocus.dispose();
    _newPasswordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _toggleCurrentPasswordVisibility() {
    ref
        .read(changePasswordControllerProvider.notifier)
        .toggleCurrentPasswordVisibility();
  }

  void _toggleNewPasswordVisibility() {
    ref
        .read(changePasswordControllerProvider.notifier)
        .toggleNewPasswordVisibility();
  }

  void _toggleConfirmPasswordVisibility() {
    ref
        .read(changePasswordControllerProvider.notifier)
        .toggleConfirmPasswordVisibility();
  }

  Widget _buildVisibilityToggle(bool isVisible, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: isVisible
          ? 'hide_password_tooltip'.tr
          : 'show_password_tooltip'.tr,
      child: GestureDetector(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Icon(
            isVisible ? Icons.visibility : Icons.visibility_off,
            size: 22.h,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ChangePasswordState>(changePasswordControllerProvider, (
      previous,
      next,
    ) {
      next.state == StateEnum.loadingDialog
          ? _loader.show(context)
          : _loader.hide();

      if (next.isSuccess) {
        AppSnackBar.showSuccess(context, next.message);
      } else if (next.state == StateEnum.errorSnackBar) {
        AppSnackBar.showError(context, next.message ?? 'error'.tr);
      }
    });

    final changePasswordState = ref.watch(changePasswordControllerProvider);

    return Scaffold(
      appBar: CommonAppBar(title: 'change_password'.tr),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      CommonTextField(
                        controller: currentPasswordController,
                        focusNode: _currentPasswordFocus,
                        label: 'current_password'.tr,
                        hintText: 'enter_current_password'.tr,
                        obscureText: !changePasswordState.showCurrentPassword,
                        textInputAction: TextInputAction.next,
                        suffixIcon: _buildVisibilityToggle(
                          changePasswordState.showCurrentPassword,
                          _toggleCurrentPasswordVisibility,
                        ),
                        validator: ValidationHelper.validateField,
                        onSubmitted: (_) => FocusScope.of(
                          context,
                        ).requestFocus(_newPasswordFocus),
                      ),
                      SizedBox(height: 20.h),
                      CommonTextField(
                        controller: newPasswordController,
                        focusNode: _newPasswordFocus,
                        label: 'new_password'.tr,
                        hintText: 'enter_new_password'.tr,
                        obscureText: !changePasswordState.showNewPassword,
                        textInputAction: TextInputAction.next,
                        suffixIcon: _buildVisibilityToggle(
                          changePasswordState.showNewPassword,
                          _toggleNewPasswordVisibility,
                        ),
                        // Validate while typing for instant feedback.
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: (value) {
                          final baseError = ValidationHelper.validatePassword(
                            value,
                          );
                          if (baseError != null) return baseError;
                          if (value != null &&
                              value == currentPasswordController.text.trim()) {
                            return 'error_same_password'.tr;
                          }
                          return null;
                        },
                        onSubmitted: (_) => FocusScope.of(
                          context,
                        ).requestFocus(_confirmPasswordFocus),
                      ),
                      // The password rule list shows only while the
                      // new-password field is focused, like the sign-up
                      // screen. FocusNode is a Listenable, so only this
                      // builder rebuilds on focus changes.
                      ListenableBuilder(
                        listenable: _newPasswordFocus,
                        builder: (context, _) => _newPasswordFocus.hasFocus
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: EdgeInsets.only(top: 8.h),
                                  child: Text(
                                    'password_hint'.tr,
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      SizedBox(height: 20.h),
                      CommonTextField(
                        controller: confirmPasswordController,
                        focusNode: _confirmPasswordFocus,
                        label: 'confirm_password'.tr,
                        hintText: 'confirm_password'.tr,
                        obscureText: !changePasswordState.showConfirmPassword,
                        textInputAction: TextInputAction.done,
                        suffixIcon: _buildVisibilityToggle(
                          changePasswordState.showConfirmPassword,
                          _toggleConfirmPasswordVisibility,
                        ),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: (value) {
                          return ValidationHelper.validateConfirmPassword(
                            value,
                            newPasswordController.text,
                          );
                        },
                        onSubmitted: (_) => handleSubmit(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(16.w),
              child: AppButton(
                'confirm'.tr,
                width: double.maxFinite,
                onPressed: handleSubmit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
