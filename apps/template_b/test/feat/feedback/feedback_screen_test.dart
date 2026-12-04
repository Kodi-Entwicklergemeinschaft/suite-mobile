import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/feedback/domain/use_case/feedback_usecase.dart';
import 'package:template_b/feat/feedback/model/request/feedback_request_model.dart';
import 'package:template_b/feat/feedback/model/response/feedback_response_model.dart';
import 'package:template_b/feat/feedback/presentation/feedback_screen.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../helpers/small_features_fakes.dart';

class _MockUsecase extends Mock implements FeedbackUsecase {}

void main() {
  late _MockUsecase usecase;

  setUpAll(() => registerFallbackValue(FeedbackRequestModel()));
  setUp(() => usecase = _MockUsecase());

  List<Override> overrides({bool loggedIn = false, ProfileState? profile}) => [
    feedbackUseCaseProvider.overrideWithValue(usecase),
    authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
    profileControllerProvider.overrideWith(() => FakeProfileNotifier(profile)),
  ];

  testWidgets('renders two fields', (tester) async {
    await tester.pumpL10n(const FeedbackScreen(), overrides: overrides());
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.byType(AppButton), findsOneWidget);
  });

  testWidgets('empty submit shows required errors', (tester) async {
    await tester.pumpL10n(const FeedbackScreen(), overrides: overrides());
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.text('error_field_required'), findsNWidgets(2));
    verifyNever(() => usecase.call(any()));
  });

  testWidgets('invalid email shows error', (tester) async {
    await tester.pumpL10n(const FeedbackScreen(), overrides: overrides());
    final f = find.byType(TextFormField);
    await tester.enterText(f.at(0), 'bad');
    await tester.enterText(f.at(1), 'text');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.text('error_invalid_email'), findsOneWidget);
    verifyNever(() => usecase.call(any()));
  });

  testWidgets('valid submit calls usecase and clears information', (
    tester,
  ) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) async => Right(FeedbackResponseModel(message: 'ok')));
    await tester.pumpL10n(const FeedbackScreen(), overrides: overrides());
    final f = find.byType(TextFormField);
    await tester.enterText(f.at(0), 'a@b.de');
    await tester.enterText(f.at(1), 'nice app');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    final req =
        verify(() => usecase.call(captureAny())).captured.single
            as FeedbackRequestModel;
    expect(req.email, 'a@b.de');
    expect(req.information, 'nice app');
    expect(find.text('nice app'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('failure shows snackbar with error text', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) async => Left(Exception('offline')));
    await tester.pumpL10n(const FeedbackScreen(), overrides: overrides());
    final f = find.byType(TextFormField);
    await tester.enterText(f.at(0), 'a@b.de');
    await tester.enterText(f.at(1), 'nice app');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('nice app'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('logged in user email is autofilled from profile', (
    tester,
  ) async {
    final profile = ProfileState(data: ProfileModel(email: 'me@x.de'));
    await tester.pumpL10n(
      const FeedbackScreen(),
      overrides: overrides(loggedIn: true, profile: profile),
    );
    expect(find.text('me@x.de'), findsOneWidget);
  });
}
