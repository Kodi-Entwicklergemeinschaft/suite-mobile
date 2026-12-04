import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/email_change_controller.dart';
import 'package:template_b/feat/auth/state/email_change_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/core/utils/validation_helper.dart';
import 'package:template_b/routes/app_routes.dart';

class ChangeEmailScreen extends BaseStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  String get screenName => AppRouteConstants.changeEmail.name;

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState
    extends BaseStatefulWidgetState<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newEmailController = TextEditingController();
  final _loader = LoadingDialog();

  @override
  void dispose() {
    _newEmailController.dispose();
    super.dispose();
  }

  void _handleSendCode() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      trackEvent(
        AnalyticsEvent(
          category: 'settings',
          action: 'change_email_send_code_click',
          name: 'change_email_screen',
        ),
      );
      ref
          .read(emailChangeControllerProvider.notifier)
          .requestEmailChange(newEmail: _newEmailController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentEmail = ref.watch(profileControllerProvider).data?.email;

    ref.listen<EmailChangeState>(emailChangeControllerProvider, (
      previous,
      next,
    ) {
      next.state == StateEnum.loadingDialog
          ? _loader.show(context)
          : _loader.hide();

      if (next.isSuccess && next.newEmail != null) {
        if (next.message != null && next.message!.isNotEmpty) {
          AppSnackBar.showSuccess(context, next.message!);
        }
        context.pushNamed(
          AppRouteConstants.changeEmailVerify.name,
          extra: next.newEmail,
        );
      } else if (next.state == StateEnum.errorSnackBar) {
        AppSnackBar.showError(context, next.message ?? 'error'.tr);
      }
    });

    return Scaffold(
      appBar: CommonAppBar(
        title: 'change_email'.tr,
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
                  if (currentEmail != null && currentEmail.isNotEmpty) ...[
                    CommonText(
                      titleText: 'current_email'.tr,
                      textStyle: TextStyle(
                        fontSize: 13.sp,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    CommonText(
                      titleText: currentEmail,
                      textStyle: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 24.h),
                  ],
                  CommonTextField(
                    label: 'new_email'.tr,
                    hintText: 'new_email'.tr,
                    controller: _newEmailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: ValidationHelper.validateEmail,
                    onSubmitted: (_) => _handleSendCode(),
                  ),
                  SizedBox(height: 19.h),
                  AppButton(
                    'send_verification_code'.tr,
                    mainAxisSize: MainAxisSize.max,
                    onPressed: _handleSendCode,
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
