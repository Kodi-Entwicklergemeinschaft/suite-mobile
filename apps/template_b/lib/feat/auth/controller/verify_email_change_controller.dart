import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/state/verify_email_change_state.dart';
import 'package:template_b/feat/auth/domain/usecases/email_change_usecase.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_confirm_request_model.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';

/// Resend cooldown shown to the user. The backend enforces a 20-minute
/// window silently (returns 200 without sending), but a shorter frontend
/// countdown keeps the "Resend" button from being spammed while still
/// letting the user retry sooner than 20 minutes if the backend allows it.
const int _resendCooldownSeconds = 30;

/// Provider for the "verify email change" controller
final verifyEmailChangeControllerProvider =
    NotifierProvider.autoDispose<
      VerifyEmailChangeNotifier,
      VerifyEmailChangeState
    >(() {
      return VerifyEmailChangeNotifier();
    });

/// Notifier managing the "verify email change" step (step 2: OTP entry + resend)
class VerifyEmailChangeNotifier extends Notifier<VerifyEmailChangeState> {
  late RequestEmailChangeUseCase _requestEmailChangeUseCase;
  late ConfirmEmailChangeUseCase _confirmEmailChangeUseCase;
  Timer? _resendTimer;

  @override
  VerifyEmailChangeState build() {
    _requestEmailChangeUseCase = ref.read(requestEmailChangeUseCaseProvider);
    _confirmEmailChangeUseCase = ref.read(confirmEmailChangeUseCaseProvider);
    ref.onDispose(() => _resendTimer?.cancel());
    _resendTimer = _createResendTimer();
    return const VerifyEmailChangeState(
      resendSecondsRemaining: _resendCooldownSeconds,
    );
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    state = state.copyWith(resendSecondsRemaining: _resendCooldownSeconds);
    _resendTimer = _createResendTimer();
  }

  Timer _createResendTimer() {
    return Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = state.resendSecondsRemaining - 1;
      if (remaining <= 0) {
        timer.cancel();
        state = state.copyWith(resendSecondsRemaining: 0);
      } else {
        state = state.copyWith(resendSecondsRemaining: remaining);
      }
    });
  }

  /// Submit the OTP to confirm the email change
  Future<void> confirmEmailChange({required String otp}) async {
    state = state.copyWith(state: StateEnum.loadingDialog);

    final result = await _confirmEmailChangeUseCase.call(
      EmailChangeConfirmRequestModel(otp: otp),
    );

    await result.fold(
      (error) async {
        state = state.copyWith(
          state: StateEnum.errorSnackBar,
          message: error.toString(),
        );
      },
      (response) async {
        // The backend has swapped the email — refetch and await it before
        // reporting success, so the drawer/profile card/edit-profile screen
        // have the new email by the time the caller navigates away. A bare
        // `ref.read(...).refreshProfile()` without awaiting risks the fetch
        // landing after `profileControllerProvider` (autoDispose) has
        // already lost its last listener and been torn down, silently
        // dropping the result until the app is restarted.
        await ref.read(profileControllerProvider.notifier).refreshProfile();
        state = state.copyWith(
          state: StateEnum.success,
          message: response.message,
        );
      },
    );
  }

  /// Resend the OTP to the same new email address
  Future<void> resend({required String newEmail}) async {
    if (!state.canResend) return;

    state = state.copyWith(state: StateEnum.loadingDialog);

    final result = await _requestEmailChangeUseCase.call(
      EmailChangeRequestModel(newEmail: newEmail),
    );

    result.fold(
      (error) {
        state = state.copyWith(
          state: StateEnum.errorSnackBar,
          message: error.toString(),
        );
      },
      (response) {
        state = state.copyWith(
          state: StateEnum.initial,
          message: response.message,
        );
        _startResendCooldown();
      },
    );
  }
}
