import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/email_change_controller.dart';
import 'package:template_b/feat/auth/controller/verify_email_change_controller.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_confirm_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/email_change_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/email_change_usecase.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../../helpers/provider_container.dart';

class MockRequestUc extends Mock implements RequestEmailChangeUseCase {}

class MockConfirmUc extends Mock implements ConfirmEmailChangeUseCase {}

class _FakeRequest extends Fake implements EmailChangeRequestModel {}

class _FakeConfirm extends Fake implements EmailChangeConfirmRequestModel {}

class _FakeProfile extends ProfileNotifier {
  int refreshCalls = 0;

  @override
  ProfileState build() => ProfileState();

  @override
  Future<void> refreshProfile() async => refreshCalls++;
}

void main() {
  late MockRequestUc requestUc;
  late MockConfirmUc confirmUc;

  setUpAll(() {
    registerFallbackValue(_FakeRequest());
    registerFallbackValue(_FakeConfirm());
  });

  setUp(() {
    requestUc = MockRequestUc();
    confirmUc = MockConfirmUc();
  });

  group('EmailChangeNotifier', () {
    ProviderContainer build() => makeContainer(
      overrides: [
        requestEmailChangeUseCaseProvider.overrideWithValue(requestUc),
      ],
    );

    test('success stores newEmail and message', () async {
      when(() => requestUc(any())).thenAnswer(
        (_) async => Right(EmailChangeResponseModel(message: 'otp sent')),
      );
      final c = build();
      final states = <StateEnum>[];
      c.listen(emailChangeControllerProvider, (_, n) => states.add(n.state));
      await c
          .read(emailChangeControllerProvider.notifier)
          .requestEmailChange(newEmail: 'n@x.de');
      expect(states, [StateEnum.loadingDialog, StateEnum.success]);
      final s = c.read(emailChangeControllerProvider);
      expect(s.newEmail, 'n@x.de');
      expect(s.message, 'otp sent');
      final req =
          verify(() => requestUc(captureAny())).captured.single
              as EmailChangeRequestModel;
      expect(req.newEmail, 'n@x.de');
    });

    test('failure -> errorSnackBar, reset -> initial', () async {
      when(
        () => requestUc(any()),
      ).thenAnswer((_) async => Left(Exception('e')));
      final c = build();
      final n = c.read(emailChangeControllerProvider.notifier);
      await n.requestEmailChange(newEmail: 'n@x.de');
      final s = c.read(emailChangeControllerProvider);
      expect(s.state, StateEnum.errorSnackBar);
      expect(s.newEmail, isNull);
      n.reset();
      expect(c.read(emailChangeControllerProvider).state, StateEnum.initial);
    });
  });

  group('VerifyEmailChangeNotifier', () {
    late _FakeProfile profile;

    ProviderContainer build() {
      profile = _FakeProfile();
      return makeContainer(
        overrides: [
          requestEmailChangeUseCaseProvider.overrideWithValue(requestUc),
          confirmEmailChangeUseCaseProvider.overrideWithValue(confirmUc),
          profileControllerProvider.overrideWith(() => profile),
        ],
      );
    }

    test('starts with a 30 second resend cooldown that counts down', () {
      fakeAsync((async) {
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        expect(sub.read().resendSecondsRemaining, 30);
        expect(sub.read().canResend, isFalse);

        async.elapse(const Duration(seconds: 10));
        expect(sub.read().resendSecondsRemaining, 20);

        async.elapse(const Duration(seconds: 20));
        expect(sub.read().resendSecondsRemaining, 0);
        expect(sub.read().canResend, isTrue);
        sub.close();
        c.dispose();
      });
    });

    test('resend is ignored while cooldown is active', () {
      fakeAsync((async) {
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        c
            .read(verifyEmailChangeControllerProvider.notifier)
            .resend(newEmail: 'n@x.de');
        async.flushMicrotasks();
        verifyNever(() => requestUc(any()));
        expect(sub.read().state, StateEnum.initial);
        sub.close();
        c.dispose();
      });
    });

    test('resend after cooldown re-requests and restarts cooldown', () {
      fakeAsync((async) {
        when(() => requestUc(any())).thenAnswer(
          (_) async => Right(EmailChangeResponseModel(message: 'again')),
        );
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        async.elapse(const Duration(seconds: 30));
        expect(sub.read().canResend, isTrue);

        c
            .read(verifyEmailChangeControllerProvider.notifier)
            .resend(newEmail: 'n@x.de');
        async.flushMicrotasks();

        verify(() => requestUc(any())).called(1);
        expect(sub.read().state, StateEnum.initial);
        // Current behaviour: restarting the cooldown goes through copyWith,
        // which drops the response message.
        expect(sub.read().message, isNull);
        expect(sub.read().resendSecondsRemaining, 30);
        sub.close();
        c.dispose();
      });
    });

    test('resend failure -> errorSnackBar and cooldown not restarted', () {
      fakeAsync((async) {
        when(
          () => requestUc(any()),
        ).thenAnswer((_) async => Left(Exception('no')));
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        async.elapse(const Duration(seconds: 30));
        c
            .read(verifyEmailChangeControllerProvider.notifier)
            .resend(newEmail: 'n@x.de');
        async.flushMicrotasks();
        expect(sub.read().state, StateEnum.errorSnackBar);
        expect(sub.read().resendSecondsRemaining, 0);
        sub.close();
        c.dispose();
      });
    });

    test('confirm success refreshes profile before reporting success', () {
      fakeAsync((async) {
        when(() => confirmUc(any())).thenAnswer(
          (_) async => Right(EmailChangeResponseModel(message: 'done')),
        );
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        c
            .read(verifyEmailChangeControllerProvider.notifier)
            .confirmEmailChange(otp: '123456');
        async.flushMicrotasks();

        expect(profile.refreshCalls, 1);
        expect(sub.read().state, StateEnum.success);
        expect(sub.read().message, 'done');
        final req =
            verify(() => confirmUc(captureAny())).captured.single
                as EmailChangeConfirmRequestModel;
        expect(req.otp, '123456');
        sub.close();
        c.dispose();
      });
    });

    test('confirm failure -> errorSnackBar and no profile refresh', () {
      fakeAsync((async) {
        when(
          () => confirmUc(any()),
        ).thenAnswer((_) async => Left(Exception('bad otp')));
        final c = build();
        final sub = c.listen(verifyEmailChangeControllerProvider, (_, _) {});
        c
            .read(verifyEmailChangeControllerProvider.notifier)
            .confirmEmailChange(otp: '000000');
        async.flushMicrotasks();
        expect(sub.read().state, StateEnum.errorSnackBar);
        expect(sub.read().message, contains('bad otp'));
        expect(profile.refreshCalls, 0);
        sub.close();
        c.dispose();
      });
    });
  });
}
