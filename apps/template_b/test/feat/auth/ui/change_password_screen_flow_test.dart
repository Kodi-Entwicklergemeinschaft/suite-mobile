import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/change_password_controller.dart';
import 'package:template_b/feat/auth/state/change_password_state.dart';
import 'package:template_b/feat/auth/ui/change_password_screen.dart';

import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

class _Pwd extends ChangePasswordNotifier {
  final submitted = <(String, String)>[];
  bool succeed = true;

  @override
  ChangePasswordState build() => const ChangePasswordState();

  @override
  Future<void> submitPasswordChange({
    required String currentPassword,
    required String newPassword,
    required void Function() onSuccess,
  }) async {
    submitted.add((currentPassword, newPassword));
    if (succeed) onSuccess();
  }

  void emit(ChangePasswordState s) => state = s;
}

void main() {
  setUpAll(initScreenHarness);

  late _Pwd fake;
  late RecordingAnalytics analytics;

  Future<void> pump(WidgetTester t) async {
    fake = _Pwd();
    analytics = RecordingAnalytics();
    await t.pumpNamedScreen(
      const ChangePasswordScreen(),
      overrides: [
        ...await profileUiOverrides(loggedIn: true, analytics: analytics),
        changePasswordControllerProvider.overrideWith(() => fake),
      ],
      stubNames: ['splash'],
    );
  }

  Finder field(int i) => find.byType(TextFormField).at(i);
  const strong = 'Str0ng!Passw0rd';

  testWidgets('valid submit tracks, sends and goes to splash on success', (
    t,
  ) async {
    await pump(t);
    await t.enterText(field(0), ' old ');
    await t.enterText(field(1), strong);
    await t.enterText(field(2), strong);
    await t.tap(find.text('confirm'));
    await t.pumpAndSettle();
    expect(fake.submitted, [('old', strong)]);
    expect(analytics.sawAction('change_password_click'), isTrue);
    expect(analytics.sawAction('change_password_success'), isTrue);
    expect(find.byKey(const ValueKey('route:/splash')), findsOneWidget);
  });

  testWidgets('failed change stays on the screen', (t) async {
    await pump(t);
    fake.succeed = false;
    await t.enterText(field(0), 'old');
    await t.enterText(field(1), strong);
    await t.enterText(field(2), strong);
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(fake.submitted, hasLength(1));
    expect(analytics.sawAction('change_password_success'), isFalse);
    expect(find.byKey(const ValueKey('route:/splash')), findsNothing);
  });

  testWidgets('new password equal to current is rejected', (t) async {
    await pump(t);
    await t.enterText(field(0), strong);
    await t.enterText(field(1), strong);
    await t.enterText(field(2), strong);
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(find.text('error_same_password'), findsOneWidget);
    expect(fake.submitted, isEmpty);
  });

  testWidgets('mismatching confirmation is rejected', (t) async {
    await pump(t);
    await t.enterText(field(0), 'old');
    await t.enterText(field(1), strong);
    await t.enterText(field(2), 'Different1!');
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(fake.submitted, isEmpty);
    expect(find.textContaining('error_'), findsOneWidget);
  });

  testWidgets('each visibility toggle flips its own field only', (t) async {
    await pump(t);
    bool obscured(int i) => t
        .widget<TextField>(
          find.descendant(of: field(i), matching: find.byType(TextField)),
        )
        .obscureText;
    expect([obscured(0), obscured(1), obscured(2)], [true, true, true]);
    final toggles = find.byIcon(Icons.visibility_off);
    expect(toggles, findsNWidgets(3));
    await t.tap(toggles.at(0));
    await t.pump();
    expect([obscured(0), obscured(1), obscured(2)], [false, true, true]);
    await t.tap(find.byIcon(Icons.visibility_off).at(0));
    await t.pump();
    expect([obscured(0), obscured(1), obscured(2)], [false, false, true]);
    await t.tap(find.byIcon(Icons.visibility_off).at(0));
    await t.pump();
    expect([obscured(0), obscured(1), obscured(2)], [false, false, false]);
    expect(find.byIcon(Icons.visibility), findsNWidgets(3));
  });

  testWidgets('keyboard actions move focus then submit', (t) async {
    await pump(t);
    await t.tap(field(0));
    await t.enterText(field(0), 'old');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    await t.enterText(field(1), strong);
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    await t.enterText(field(2), strong);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(fake.submitted, hasLength(1));
  });

  testWidgets('error state shows a snackbar', (t) async {
    await pump(t);
    fake.emit(
      const ChangePasswordState(
        state: StateEnum.errorSnackBar,
        message: 'wrong password',
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.text('wrong password'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('tapping outside unfocuses the field', (t) async {
    await pump(t);
    TextField input() => t.widget<TextField>(
      find.descendant(of: field(0), matching: find.byType(TextField)),
    );
    await t.tap(field(0));
    await t.pump();
    expect(input().focusNode!.hasFocus, isTrue);
    await t.tapAt(const Offset(5, 500));
    await t.pump();
    expect(input().focusNode!.hasFocus, isFalse);
  });
}
