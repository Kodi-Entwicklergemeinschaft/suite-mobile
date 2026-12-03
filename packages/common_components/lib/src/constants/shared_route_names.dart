/// Route names that shared packages (e.g. `common_components`) navigate to.
///
/// Packages must never import a template or an app to get a route name —
/// every template/app registers a `GoRoute` with each of these names instead.
abstract final class SharedRouteNames {
  /// `CommonWebViewWidget` with `CommonWebViewWidgetParams` as `extra`.
  static const commonWebView = 'common_web_view';

  /// `CommonPdfViewerWidget` with `CommonPdfViewerWidgetParams` as `extra`.
  static const commonPdfViewer = 'common_pdf_viewer';
}
