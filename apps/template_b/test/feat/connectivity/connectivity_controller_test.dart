import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:template_b/feat/connectivity/constant/connectivity_constant.dart';
import 'package:template_b/feat/connectivity/controller/connectivity_controller.dart';
import 'package:template_b/feat/connectivity/presentation/connectivity_screen.dart';
import 'package:template_b/feat/connectivity/state/connectivity_state.dart';

import '../../helpers/profile_l10n.dart';
import '../../helpers/provider_container.dart';

class _FakeConnectivityPlatform extends ConnectivityPlatform
    with MockPlatformInterfaceMixin {
  List<ConnectivityResult> current = [ConnectivityResult.wifi];
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;
}

void main() {
  late _FakeConnectivityPlatform platform;

  setUp(() {
    platform = _FakeConnectivityPlatform();
    ConnectivityPlatform.instance = platform;
    addTearDown(platform.controller.close);
  });

  group('ConnectivityState', () {
    test('copyWith replaces or keeps the value', () {
      final s = ConnectivityState(ConnectivityConstant.loading);
      expect(
        s
            .copyWith(connectivityConstant: ConnectivityConstant.isConnected)
            .connectivityConstant,
        ConnectivityConstant.isConnected,
      );
      expect(s.copyWith().connectivityConstant, ConnectivityConstant.loading);
    });
  });

  group('ConnectivityController', () {
    test('starts loading, then resolves to connected', () async {
      final c = makeContainer();
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.loading,
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isConnected,
      );
    });

    test('resolves to disconnected when offline at start', () async {
      platform.current = [ConnectivityResult.none];
      final c = makeContainer();
      c.read(connnectivityControllerProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isDisconnected,
      );
    });

    test('follows connectivity change events', () async {
      final c = makeContainer();
      c.listen(connnectivityControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      platform.controller.add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isDisconnected,
      );

      platform.controller.add([ConnectivityResult.mobile]);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isConnected,
      );
    });

    test('none among several results counts as disconnected', () async {
      final c = makeContainer();
      c.listen(connnectivityControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      platform.controller.add([
        ConnectivityResult.none,
        ConnectivityResult.wifi,
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isDisconnected,
      );
    });

    test('checkConnectivity re-reads the platform', () async {
      final c = makeContainer();
      c.listen(connnectivityControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      platform.current = [ConnectivityResult.none];
      await c
          .read(connnectivityControllerProvider.notifier)
          .checkConnectivity();
      expect(
        c.read(connnectivityControllerProvider).connectivityConstant,
        ConnectivityConstant.isDisconnected,
      );
    });
  });

  testWidgets('ConnectivityScreen shows the no-internet message', (
    tester,
  ) async {
    await tester.pumpAppL10n(const ConnectivityScreen());
    expect(find.text('no_internet'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
  });
}
