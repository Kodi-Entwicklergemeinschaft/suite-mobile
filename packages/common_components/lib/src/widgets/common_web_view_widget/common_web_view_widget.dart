import 'dart:io';

import 'package:common_components/common_components.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:common_components/src/widgets/common_pdf_viewer_widget/common_pdf_viewer_widget.dart';
import 'package:common_components/src/widgets/common_web_view_widget/web_view_widget_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localization_controller.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:common_components/src/constants/shared_route_names.dart';
import 'package:theme/theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

class CommonWebViewWidgetParams {
  final String url;
  final String title;
  bool? requiredShortCode;
  bool? showAppBar;
  bool? loginRequired;
  bool showCloseButton;
  double? appBarHeight;
  Color? backgroundColor;
  void Function()? onBackPressHandle;
  CommonWebViewWidgetParams({
    required this.url,
    required this.title,
    this.requiredShortCode,
    this.showAppBar,
    this.loginRequired,
    this.showCloseButton = false,
    this.appBarHeight,
    this.backgroundColor,
    this.onBackPressHandle,
  });
}

class CommonWebViewWidget extends ConsumerStatefulWidget {
  final CommonWebViewWidgetParams params;

  const CommonWebViewWidget({super.key, required this.params});

  @override
  ConsumerState<CommonWebViewWidget> createState() =>
      _CommonWebViewWidgetState();
}

class _CommonWebViewWidgetState extends ConsumerState<CommonWebViewWidget> {
  late WebViewController _controller;
  bool _webViewCanGoBack = false;

  /// Log tag — filter with: adb logcat | grep WebViewNav
  static const _navTag = '[WebViewNav]';

  /// Start of the current page load, for the load-duration in ENTER.
  DateTime? _pageStartedAt;

  void _logNav(String event, String message) =>
      debugPrint('$_navTag $event | $message');

  void _refreshCanGoBack() {
    _controller.canGoBack().then((canGoBack) {
      if (mounted) setState(() => _webViewCanGoBack = canGoBack);
    });
  }

  // Webview tabs live in an IndexedStack, so several stay mounted at once and
  // would share one loading state without this key.
  final String _instanceId = UniqueKey().toString();

  WebViewWidgetController get _provider =>
      ref.read(webViewWidgetProvider(_instanceId).notifier);

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            final ms = _pageStartedAt == null
                ? null
                : DateTime.now().difference(_pageStartedAt!).inMilliseconds;
            _logNav('ENTER ', '$url${ms == null ? '' : '  (${ms}ms)'}');
            _provider.changeLoadingStatus(false);
            _refreshCanGoBack();
          },
          onUrlChange: (change) {
            // Only callback that catches SPA pushState routes; also fires for
            // real loads, so it can't distinguish the two.
            _logNav('URLCHG', change.url ?? '(none)');
            _refreshCanGoBack();
          },
          onNavigationRequest: (request) {
            // Fires for every navigation attempt, including in-page link taps and
            // redirects — this is the line that shows where the user is going.
            _logNav(
              'REQUEST',
              '${request.url}'
                  '${request.isMainFrame ? '' : '  (subframe)'}',
            );
            final uri = Uri.tryParse(request.url);
            if (uri != null &&
                (uri.scheme == 'mailto' || uri.scheme == 'tel')) {
              _logNav(
                'EXTERN',
                'handing ${uri.scheme}: to the OS — not navigating',
              );
              launchUrl(uri);
              return NavigationDecision.prevent;
            }

            // App deep links (intent://, instagram://, …) can't render in
            // WebView (ERR_UNKNOWN_URL_SCHEME) — hand user-tapped ones to the OS.
            if (uri != null &&
                !const {
                  'http',
                  'https',
                  'about',
                  'data',
                  'blob',
                  'javascript',
                  'file',
                }.contains(uri.scheme)) {
              if (request.isMainFrame) {
                // intent://host/path#Intent;…;end → https://host/path
                // (url_launcher can't open intent:// directly).
                final target = uri.scheme == 'intent'
                    ? uri.removeFragment().replace(scheme: 'https')
                    : uri;
                launchUrl(
                  target,
                  mode: LaunchMode.externalApplication,
                ).catchError((_) => false);
              }
              return NavigationDecision.prevent;
            }

            // Android WebView can't render PDFs and loops re-requesting them.
            // Extension check only — a HEAD request here would slow every tap.
            if (Platform.isAndroid &&
                uri != null &&
                uri.path.toLowerCase().endsWith('.pdf')) {
              _logNav('PDF   ', 'routing to in-app viewer — leaving webview');
              _openPdfInViewer(request.url);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            // Subframe errors are mostly third-party embeds failing; only a
            // main-frame error means the page the user sees actually broke.
            _logNav(
              error.isForMainFrame == true ? 'FAILED' : 'warn  ',
              'url=${error.url ?? '(none)'} '
              'code=${error.errorCode} type=${error.errorType} '
              '"${error.description}"',
            );
            _provider.changeLoadingStatus(false);
          },
          onSslAuthError: (error) {
            _logNav('SSLERR', '$error');
            _provider.changeLoadingStatus(false);
          },
          onHttpError: (error) {
            _logNav(
              'HTTPER',
              'status=${error.response?.statusCode} '
                  'url=${error.request?.uri.toString() ?? '(none)'}',
            );
            _provider.changeLoadingStatus(false);
          },
          onPageStarted: (url) {
            _pageStartedAt = DateTime.now();
            _logNav('START ', url);
            _provider.changeLoadingStatus(true);
          },
        ),
      );

    final platformController = _controller.platform;
    if (platformController is WebKitWebViewController) {
      // WKWebView defaults this to false, so the left-edge swipe does nothing
      // inside the page. PopScope(canPop: false) also disables Flutter's own
      // route swipe, leaving no swipe-back at all without this.
      platformController.setAllowsBackForwardNavigationGestures(true);
    }
    if (platformController is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      AndroidWebViewCookieManager(
        const PlatformWebViewCookieManagerCreationParams(),
      ).setAcceptThirdPartyCookies(platformController, true);

      platformController.setOnConsoleMessage((message) {
        debugPrint('webview console [${message.level}]: ${message.message}');
      });

      platformController.setGeolocationPermissionsPromptCallbacks(
        onShowPrompt: (request) async {
          final status = await Permission.locationWhenInUse.request();
          return GeolocationPermissionsResponse(
            allow: status.isGranted,
            retain: true,
          );
        },
      );

      // Android's WebView doesn't natively support <input type="file">;
      // without this callback, tapping a file input does nothing. Routed
      // through the same Gallery/Camera/Files sheet every other upload
      // entry point in the app uses, per the platform-wide consistency
      // requirement — not a bespoke picker for just this surface.
      platformController.setOnShowFileSelector((params) async {
        if (!mounted) return [];
        final paths = await ref
            .read(imagePickerControllerProvider.notifier)
            .pickMediaWithDialog(
              context,
              allowMultiple: params.mode == FileSelectorMode.openMultiple,
            );
        return paths.map((path) => Uri.file(path).toString()).toList();
      });
    }

    if (widget.params.requiredShortCode != null &&
        widget.params.requiredShortCode!) {
      Future.microtask(() {
        _provider.getShortCode(
          onError: (message) {
            _logNav(
              'OTTERR',
              'short code fetch failed — page not loaded: '
                  '$message',
            );
            // Drop the spinner first, or the snackbar sits over a live one.
            _provider.changeLoadingStatus(false);
            AppSnackBar.showError(context, message);
          },
          onSuccess: (code) {
            final tenantId = dotenv.env['TENANT_ID'] ?? '';
            final lang = ref.read(localizationControllerProvider).languageCode;
            final base = Uri.parse(widget.params.url);
            // Merge, not append: deep links may already carry a query.
            final url = base.replace(
              queryParameters: {
                ...base.queryParameters,
                'ott': code,
                'tenantId': tenantId,
                'showHeader': 'false',
                'language': lang,
              },
            ).toString();
            _logNav(
              'OPEN  ',
              '$url  (ott+tenantId+showHeader+language appended)',
            );
            _openUrl(url);
          },
        );
      });
    } else {
      _logNav('OPEN  ', widget.params.url);
      _openUrl(widget.params.url);
    }
  }

  /// Classifies the entry URL once: PDFs to the in-app viewer, attachments
  /// to the browser, everything else into the WebView.
  Future<void> _openUrl(String url) async {
    if (Platform.isAndroid) {
      final kind = await _classifyUrl(url);
      if (!mounted) return;
      if (kind == _UrlKind.pdf) {
        _logNav('PDF   ', 'entry url is a PDF — replacing with in-app viewer');
        context.pushReplacementNamed(
          SharedRouteNames.commonPdfViewer,
          extra: CommonPdfViewerWidgetParams(
            url: url,
            title: widget.params.title,
          ),
        );
        return;
      }
      if (kind == _UrlKind.download) {
        _logNav('DOWNLD', 'entry url is an attachment — opening in browser');
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        if (mounted) context.pop();
        return;
      }
    }
    _controller.loadRequest(Uri.parse(url));
  }

  /// In-page PDF link: pushes so the WebView page stays behind it.
  void _openPdfInViewer(String url) {
    if (!mounted) return;
    context.pushNamed(
      SharedRouteNames.commonPdfViewer,
      extra: CommonPdfViewerWidgetParams(url: url, title: widget.params.title),
    );
  }

  void _handleRefresh() {
    _logNav('REFRSH', 'manual refresh requested');
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = ref.watch(appThemeProvider);
    final fontLightColor = appTheme.colors.fontLight;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final closeBarColor =
        isDark ? fontLightColor : Theme.of(context).colorScheme.primary;
    return PopScope(
      // Never pop on the cached flag — it updates async and goes stale.
      // _handleBack queries canGoBack() fresh on every press.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Scaffold(
        appBar: widget.params.showAppBar != null && !widget.params.showAppBar!
            ? null
            : widget.params.showCloseButton
                ? AppBar(
                    elevation: 0,
                    surfaceTintColor: Colors.transparent,
                    backgroundColor: widget.params.backgroundColor,
                    toolbarHeight: widget.params.appBarHeight ?? kToolbarHeight,
                    leading: IconButton(
                      icon: Icon(Icons.close, color: closeBarColor),
                      onPressed: () {
                        final onBackPress = widget.params.onBackPressHandle;
                        if (onBackPress != null) {
                          onBackPress();
                        } else {
                          context.pop();
                        }
                      },
                    ),
                    title: Text(
                      widget.params.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: closeBarColor,
                      ),
                    ),
                    centerTitle: true,
                    actions: [
                      IconButton(
                        icon: Icon(Icons.refresh, color: closeBarColor),
                        onPressed: _handleRefresh,
                        tooltip: 'Refresh',
                      ),
                    ],
                  )
                : CommonAppBar(
                    backgroundColor: widget.params.backgroundColor,
                    title: widget.params.title,
                    showBackButton: _webViewCanGoBack,
                    onBackPressed: () async {
                      await _handleBack(context);
                    },
                    actions: [
                      CommonIcon(
                        icon: Icons.refresh,
                        onPressed: _handleRefresh,
                        color: fontLightColor,
                        semanticsLabel: 'Refresh',
                      ),
                      if (context.canPop()) ...[
                        12.horizontalSpace,
                        CommonIcon(
                          icon: Icons.cancel,
                          onPressed: () {
                            final onBackPress = widget.params.onBackPressHandle;
                            if (onBackPress != null) {
                              onBackPress();
                            } else {
                              context.pop();
                            }
                          },
                          color: fontLightColor,
                        ),
                      ],
                    ],
                  ),
        body: _buildBody(context),
      ),
    );
  }

  Widget? _buildBody(BuildContext context) {
    final state = ref.watch(webViewWidgetProvider(_instanceId));

    return SafeArea(
      child: Column(
        children: [
          4.verticalSpace,
          Expanded(
            child: Stack(
              children: [
                // Stays mounted while loading — responsive pages pick their
                // breakpoint from this view's viewport, and mounting it late
                // made them load in their collapsed-hamburger state.
                WebViewWidget(controller: _controller),
                if (state.isLoading)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<_UrlKind> _classifyUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return _UrlKind.webpage;
    if (uri.path.toLowerCase().endsWith('.pdf')) return _UrlKind.pdf;
    try {
      final client = HttpClient();
      try {
        final request = await client.headUrl(uri);
        request.followRedirects = true;
        final response = await request.close();
        await response.drain<void>();
        final contentType =
            response.headers.value(HttpHeaders.contentTypeHeader) ?? '';
        final disposition = response.headers.value('content-disposition') ?? '';
        if (contentType.contains('application/pdf')) return _UrlKind.pdf;
        if (disposition.contains('attachment')) return _UrlKind.download;
        return _UrlKind.webpage;
      } finally {
        client.close();
      }
    } catch (_) {
      return _UrlKind.webpage;
    }
  }

  Future<void> _handleBack(BuildContext context) async {
    if (await _controller.canGoBack()) {
      _logNav('BACK  ', 'going back within webview history');
      await _controller.goBack();
      // goBack() across SPA entries may fire no callback — refresh manually.
      _refreshCanGoBack();
      return;
    }

    _logNav('BACK  ', 'no webview history left — leaving the webview');
    final onBackPress = widget.params.onBackPressHandle;

    if (onBackPress != null) {
      onBackPress();
    } else if (context.mounted && context.canPop()) {
      context.pop();
    }
  }

  @override
  void dispose() {
    _logNav('CLOSE ', 'webview disposed (title="${widget.params.title}")');
    try {
      _controller.loadRequest(Uri.parse('about:blank'));
      _controller.clearCache();
    } catch (_) {}
    super.dispose();
  }
}

enum _UrlKind { pdf, download, webpage }
