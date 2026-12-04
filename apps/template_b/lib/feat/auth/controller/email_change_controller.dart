import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/state/email_change_state.dart';
import 'package:template_b/feat/auth/domain/usecases/email_change_usecase.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';

/// Provider for the "request email change" controller
final emailChangeControllerProvider =
    NotifierProvider.autoDispose<EmailChangeNotifier, EmailChangeState>(() {
      return EmailChangeNotifier();
    });

/// Notifier managing the "request email change" step (step 1)
class EmailChangeNotifier extends Notifier<EmailChangeState> {
  late RequestEmailChangeUseCase _requestEmailChangeUseCase;

  @override
  EmailChangeState build() {
    _requestEmailChangeUseCase = ref.read(requestEmailChangeUseCaseProvider);
    return const EmailChangeState();
  }

  /// Request an OTP be sent to [newEmail]
  Future<void> requestEmailChange({required String newEmail}) async {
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
          state: StateEnum.success,
          message: response.message,
          newEmail: newEmail,
        );
      },
    );
  }

  /// Reset state to initial
  void reset() {
    state = const EmailChangeState();
  }
}
