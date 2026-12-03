import 'package:common_components/src/app_info/controller/app_info_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test('AppInfoController.getAppVersion', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'com.test',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final version = await AppInfoController.getAppVersion();
    expect(version, '1.0.0');
  });
}
