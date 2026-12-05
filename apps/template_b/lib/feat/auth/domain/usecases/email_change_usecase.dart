import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import '../repositories/auth_repository.dart';
import '../../data/models/request_model/email_change_request_model.dart';
import '../../data/models/request_model/email_change_confirm_request_model.dart';
import '../../data/models/respnse_model/email_change_response_model.dart';
import '../../data/repositories/auth_repository_impl.dart';

/// Provider for request-email-change usecase
final requestEmailChangeUseCaseProvider = Provider<RequestEmailChangeUseCase>((
  ref,
) {
  final authRepository = ref.watch(authRepositoryProvider);
  return RequestEmailChangeUseCase(authRepository);
});

/// Usecase for requesting an email change (sends OTP to new email)
class RequestEmailChangeUseCase {
  final AuthRepository _authRepository;

  RequestEmailChangeUseCase(this._authRepository);

  Future<Either<Exception, EmailChangeResponseModel>> call(
    EmailChangeRequestModel request,
  ) async {
    return await _authRepository.requestEmailChange(request);
  }
}

/// Provider for confirm-email-change usecase
final confirmEmailChangeUseCaseProvider = Provider<ConfirmEmailChangeUseCase>((
  ref,
) {
  final authRepository = ref.watch(authRepositoryProvider);
  return ConfirmEmailChangeUseCase(authRepository);
});

/// Usecase for confirming an email change with the OTP
class ConfirmEmailChangeUseCase {
  final AuthRepository _authRepository;

  ConfirmEmailChangeUseCase(this._authRepository);

  Future<Either<Exception, EmailChangeResponseModel>> call(
    EmailChangeConfirmRequestModel request,
  ) async {
    return await _authRepository.confirmEmailChange(request);
  }
}
