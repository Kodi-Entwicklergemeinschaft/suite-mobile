import 'package:common_components/src/device_info/controller/device_info_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DeviceInfoController', () {
    final ctrl = DeviceInfoController();
    expect(ctrl, isA<DeviceInfoController>());
  });
}
