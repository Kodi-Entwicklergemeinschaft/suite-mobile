import 'package:common_components/common_components.dart';
import 'package:common_components/src/short_code/controller/controller.dart';
import 'package:common_components/src/widgets/common_web_view_widget/web_view_widget_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keyed per widget instance — concurrently mounted webviews would otherwise
/// overwrite each other's loading state.
final webViewWidgetProvider = NotifierProvider.autoDispose
    .family<WebViewWidgetController, WebViewWidgetState, String>(
  (instanceId) => WebViewWidgetController(),
);

class WebViewWidgetController extends Notifier<WebViewWidgetState> {
  ShortCodeController get shortCodeController =>
      ref.read(shortCodeControllerProvider);

  @override
  WebViewWidgetState build() {
    return WebViewWidgetState(true);
  }

  void changeLoadingStatus(bool isLoading) {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: isLoading);
  }

  getShortCode({
    required Function(String message) onError,
    required Function(String code) onSuccess,
  }) async {
    final result = await shortCodeController.getShortCode();
    if (!ref.mounted) return;
    result.fold(
      (l) {
        debugPrint('Error fetching short code: $l');
        // Without this the caller never learns the OTT fetch failed, so
        // _openUrl is never reached and the webview spins forever.
        onError(l.toString());
      },
      (r) async {
        onSuccess(r ?? '');
      },
    );
  }
}
