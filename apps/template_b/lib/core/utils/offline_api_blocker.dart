import 'package:network/network.dart';
import 'package:flutter/foundation.dart';
import 'package:template_b/core/utils/config_mode.dart';

/// Safety net for offline/demo mode (see [isLiveMode]).
///
/// Every data source already answers from bundled config or local stubs when
/// there is no backend. This interceptor guarantees that nothing slips
/// through: in offline mode any request that still reaches the API client is
/// rejected before it leaves the device, and printed so it can be found and
/// given a proper offline fallback.
class OfflineApiBlocker extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (isLiveMode) {
      handler.next(options);
      return;
    }
    debugPrint(
      '[OFFLINE] Blocked API call: ${options.method} ${options.uri.path}',
    );
    handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
        error: 'Offline/demo mode: API calls are disabled',
      ),
    );
  }
}
