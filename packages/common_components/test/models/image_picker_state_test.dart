import 'package:common_components/src/widgets/image_picker/state/image_picker_state.dart';
import 'package:common_components/src/widgets/common_web_view_widget/web_view_widget_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImagePickerState', () {
    test('copyWith', () {
      final state = ImagePickerState();
      final state2 = state.copyWith();
      expect(state2, isA<ImagePickerState>());
    });
  });

  group('WebViewWidgetState', () {
    test('copyWith', () {
      final state = WebViewWidgetState(true);
      expect(state.isLoading, true);
      final state2 = state.copyWith(isLoading: false);
      expect(state2.isLoading, false);
      final state3 = state.copyWith();
      expect(state3.isLoading, true);
    });
  });
}
