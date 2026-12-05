import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/contact/domain/use_case/contact_usecase.dart';
import 'package:template_b/feat/contact/model/request/contact_request_model.dart';
import 'package:template_b/feat/contact/model/response/contact_response_model.dart';
import 'package:template_b/feat/contact/presentation/contact_screen.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';

import '../../helpers/small_features_fakes.dart';

class _MockUsecase extends Mock implements ContactUsecase {}

void main() {
  late _MockUsecase usecase;

  setUpAll(() {
    registerFallbackValue(ContactRequestModel());
  });

  setUp(() {
    usecase = _MockUsecase();
  });

  List<Override> overrides({bool loggedIn = false}) => [
    contactUseCaseProvider.overrideWithValue(usecase),
    authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
    profileControllerProvider.overrideWith(() => FakeProfileNotifier()),
  ];

  testWidgets('renders five fields and a submit button', (tester) async {
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    expect(find.byType(TextFormField), findsNWidgets(5));
    expect(find.byType(AppButton), findsOneWidget);
  });

  testWidgets('empty submit shows required errors and does not call usecase', (
    tester,
  ) async {
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    await tester.ensureVisible(find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.text('error_field_required'), findsNWidgets(5));
    verifyNever(() => usecase(any()));
  });

  testWidgets('invalid email and phone show specific errors', (tester) async {
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'John');
    await tester.enterText(fields.at(1), 'Doe');
    await tester.enterText(fields.at(2), 'not-an-email');
    await tester.enterText(fields.at(3), 'abc');
    await tester.enterText(fields.at(4), 'hello');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.text('error_invalid_email'), findsOneWidget);
    expect(find.text('error_invalid_phone'), findsOneWidget);
    verifyNever(() => usecase(any()));
  });

  testWidgets('valid form submits request and clears fields on success', (
    tester,
  ) async {
    when(
      () => usecase(any()),
    ).thenAnswer((_) async => Right(ContactResponseModel(message: 'sent')));
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'John');
    await tester.enterText(fields.at(1), 'Doe');
    await tester.enterText(fields.at(2), 'john@doe.de');
    await tester.enterText(fields.at(3), '+49 123 456');
    await tester.enterText(fields.at(4), 'hello');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();

    final req =
        verify(() => usecase(captureAny())).captured.single
            as ContactRequestModel;
    expect(req.firstName, 'John');
    expect(req.lastName, 'Doe');
    expect(req.email, 'john@doe.de');
    expect(req.phoneNumber, '+49 123 456');
    expect(req.message, 'hello');
    expect(find.text('john@doe.de'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('failure shows error snackbar and keeps input', (tester) async {
    when(
      () => usecase(any()),
    ).thenAnswer((_) async => Left(Exception('server down')));
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'John');
    await tester.enterText(fields.at(1), 'Doe');
    await tester.enterText(fields.at(2), 'john@doe.de');
    await tester.enterText(fields.at(3), '123');
    await tester.enterText(fields.at(4), 'hello');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('server down'), findsOneWidget);
    expect(find.text('john@doe.de'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('shows loading overlay while submitting', (tester) async {
    final completer = Completer<Either<Exception, ContactResponseModel>>();
    when(() => usecase(any())).thenAnswer((_) => completer.future);
    await tester.pumpL10n(const ContactScreen(), overrides: overrides());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'John');
    await tester.enterText(fields.at(1), 'Doe');
    await tester.enterText(fields.at(2), 'john@doe.de');
    await tester.enterText(fields.at(3), '123');
    await tester.enterText(fields.at(4), 'hello');
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completer.complete(Right(ContactResponseModel(message: 'ok')));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
