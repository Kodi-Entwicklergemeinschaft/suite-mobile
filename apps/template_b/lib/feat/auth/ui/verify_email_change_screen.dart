import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/verify_email_change_controller.dart';
import 'package:template_b/feat/auth/state/verify_email_change_state.dart';
import 'package:template_b/routes/app_routes.dart';

class VerifyEmailChangeScreen extends BaseStatefulWidget {
  final String newEmail;

  const VerifyEmailChangeScreen({required this.newEmail, super.key});

  @override
  String get screenName => AppRouteConstants.changeEmailVerify.name;

  @override
  ConsumerState<VerifyEmailChangeScreen> createState() =>
      _VerifyEmailChangeScreenState();
}

class _VerifyEmailChangeScreenState
    extends BaseStatefulWidgetState<VerifyEmailChangeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  final _loader = LoadingDialog();

  static final _digitsOnlyRegex = RegExp(r'^\d+$');

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  String? _validateOtp(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'error_field_required';
    }
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return 'error_invalid_otp';
    }
    return null;
  }

  void _handleConfirm() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      trackEvent(
        AnalyticsEvent(
          category: 'settings',
          action: 'change_email_confirm_click',
          name: 'verify_email_change_screen',
        ),
      );
      ref
          .read(verifyEmailChangeControllerProvider.notifier)
          .confirmEmailChange(otp: _otpController.text.trim());
    }
  }

  void _handleResend() {
    trackEvent(
      AnalyticsEvent(
        category: 'settings',
        action: 'change_email_resend_click',
        name: 'verify_email_change_screen',
      ),
    );
    ref
        .read(verifyEmailChangeControllerProvider.notifier)
        .resend(newEmail: widget.newEmail);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<VerifyEmailChangeState>(verifyEmailChangeControllerProvider, (
      previous,
      next,
    ) {
      next.state == StateEnum.loadingDialog
          ? _loader.show(context)
          : _loader.hide();

      if (next.isSuccess) {
        AppSnackBar.showSuccess(
          context,
          next.message ?? 'email_change_success'.tr,
        );
        context.goNamed(AppRouteConstants.bottomNavigation.name);
      } else if (next.state == StateEnum.errorSnackBar) {
        _otpController.clear();
        AppSnackBar.showError(context, next.message ?? 'error'.tr);
      } else if (previous?.state == StateEnum.loadingDialog &&
          next.state == StateEnum.initial) {
        // Successful resend (no new OTP guaranteed — anti-enumeration)
        AppSnackBar.showSuccess(
          context,
          next.message ?? 'email_change_request_sent'.tr,
        );
      }
    });

    final verifyState = ref.watch(verifyEmailChangeControllerProvider);

    return Scaffold(
      appBar: CommonAppBar(
        title: 'verify_email_code'.tr,
        centerTitle: true,
        showBackButton: true,
        onBackPressed: () => context.pop(),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 32.h),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommonText(
                    titleText: 'enter_verification_code_hint'.tr,
                    textStyle: TextStyle(
                      fontSize: 14.sp,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  CommonTextField(
                    label: 'verify_email_code'.tr,
                    hintText: 'verify_email_code'.tr,
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    validator: _validateOtp,
                    onSubmitted: (_) => _handleConfirm(),
                  ),
                  SizedBox(height: 19.h),
                  AppButton(
                    'confirm'.tr,
                    mainAxisSize: MainAxisSize.max,
                    onPressed: _handleConfirm,
                  ),
                  SizedBox(height: 16.h),
                  Center(
                    child: TextButton(
                      onPressed: verifyState.canResend ? _handleResend : null,
                      child: CommonText(
                        titleText: verifyState.canResend
                            ? 'resend_code'.tr
                            : 'resend_code_in'.trParams({
                                'seconds': verifyState.resendSecondsRemaining
                                    .toString(),
                              }),
                        textStyle: TextStyle(fontSize: 14.sp),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
