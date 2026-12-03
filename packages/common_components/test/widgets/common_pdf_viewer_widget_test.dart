import 'package:common_components/src/widgets/common_pdf_viewer_widget/common_pdf_viewer_widget.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('params hold url and title', () {
    final params = CommonPdfViewerWidgetParams(
      url: 'https://example.com/a.pdf',
      title: 'Report',
    );
    expect(params.url, 'https://example.com/a.pdf');
    expect(params.title, 'Report');
  });
}
