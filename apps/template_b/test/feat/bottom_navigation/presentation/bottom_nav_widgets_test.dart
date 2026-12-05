import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/bottom_navigation/model/ui_model/bottom_nav_bar_model.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import 'package:template_b/feat/bottom_navigation/presentation/dynamic_bottom_nav_bar.dart';

import '../../../helpers/profile_l10n.dart';

BottomNavBarModel _model(int n) => BottomNavBarModel(
  items: List.generate(
    n,
    (i) => NavItemModel(iconUrl: 'assets/none_$i.svg', label: 'Tab $i'),
  ),
);

void main() {
  group('DynamicBottomNavBar', () {
    testWidgets('renders one label per item', (tester) async {
      await tester.pumpAppL10n(DynamicBottomNavBar(config: _model(4)));
      for (var i = 0; i < 4; i++) {
        expect(find.text('Tab $i'), findsOneWidget);
      }
    });

    testWidgets('tap reports the tapped index', (tester) async {
      final taps = <int>[];
      await tester.pumpAppL10n(
        DynamicBottomNavBar(config: _model(3), onNavItemTapped: taps.add),
      );
      await tester.tap(find.text('Tab 2'));
      await tester.tap(find.text('Tab 0'));
      expect(taps, [2, 0]);
    });

    testWidgets('selected tab is exposed as selected to semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpAppL10n(
        DynamicBottomNavBar(config: _model(3), currentIndex: 1),
      );
      final selected = tester.getSemantics(find.bySemanticsLabel('Tab 1'));
      // ignore: deprecated_member_use
      expect(
        selected.getSemanticsData().hasFlag(SemanticsFlag.isSelected),
        true,
      );
      final other = tester.getSemantics(find.bySemanticsLabel('Tab 0'));
      // ignore: deprecated_member_use
      expect(other.getSemanticsData().hasFlag(SemanticsFlag.isSelected), false);
      handle.dispose();
    });

    testWidgets('with add-listing notch indices skip the center gap', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpAppL10n(
        DynamicBottomNavBar(
          config: _model(4),
          showAddListingNotch: true,
          onNavItemTapped: taps.add,
        ),
      );
      expect(find.byType(PhysicalShape), findsWidgets);
      await tester.tap(find.text('Tab 1'));
      await tester.tap(find.text('Tab 2'));
      await tester.tap(find.text('Tab 3'));
      expect(taps, [1, 2, 3]);
    });

    testWidgets('item without label renders no text', (tester) async {
      await tester.pumpAppL10n(
        DynamicBottomNavBar(
          config: BottomNavBarModel(
            items: [NavItemModel(iconUrl: 'assets/x.svg')],
          ),
        ),
      );
      expect(find.byType(CommonText), findsNothing);
    });
  });

  group('AuthRequiredNavScreen', () {
    testWidgets('prompts for login with a sign in button', (tester) async {
      await tester.pumpAppL10n(const AuthRequiredNavScreen());
      expect(find.text('please_login_to_continue'), findsOneWidget);
      expect(find.text('sign_in'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
    });
  });

  group('showGuestSignInDialog', () {
    testWidgets('shows dialog and cancel closes it', (tester) async {
      await tester.pumpAppL10n(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showGuestSignInDialog(context),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('please_login_to_continue'), findsOneWidget);
      await tester.tap(find.text('cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
