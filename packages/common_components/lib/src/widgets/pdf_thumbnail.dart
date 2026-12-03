import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:pdfx/pdfx.dart';

import 'common_shimmer.dart';

/// Renders the first page of a PDF as an image thumbnail — from a local
/// [file] (a freshly-picked, not-yet-uploaded PDF) or a remote [url] (an
/// already-uploaded one). The remote PDF is downloaded once via
/// [DefaultCacheManager] — the same on-disk cache [CommonImage]'s network
/// images use — so repeated builds (e.g. list scrolling) don't re-download
/// it.
///
/// Falls back to [errorBuilder] (a plain PDF icon by default) if the file
/// can't be rendered — corrupt PDF, offline with nothing cached, etc.
class PdfThumbnail extends StatefulWidget {
  final File? file;
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget Function(BuildContext context)? errorBuilder;

  const PdfThumbnail({
    super.key,
    this.file,
    this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorBuilder,
  }) : assert(
          file != null || url != null,
          'PdfThumbnail needs either a local file or a url',
        );

  @override
  State<PdfThumbnail> createState() => _PdfThumbnailState();
}

class _PdfThumbnailState extends State<PdfThumbnail> {
  late Future<Uint8List> _thumbnailFuture;

  @override
  void initState() {
    super.initState();
    _thumbnailFuture = _render();
  }

  @override
  void didUpdateWidget(covariant PdfThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file?.path != widget.file?.path ||
        oldWidget.url != widget.url) {
      _thumbnailFuture = _render();
    }
  }

  Future<Uint8List> _render() async {
    final path = widget.file?.path ??
        (await DefaultCacheManager().getSingleFile(widget.url!)).path;
    final document = await PdfDocument.openFile(path);
    try {
      final page = await document.getPage(1);
      try {
        final rendered = await page.render(
          width: page.width * 2,
          height: page.height * 2,
          format: PdfPageImageFormat.png,
        );
        final bytes = rendered?.bytes;
        if (bytes == null) throw StateError('Failed to render PDF page');
        return bytes;
      } finally {
        await page.close();
      }
    } finally {
      await document.close();
    }
  }

  Widget _defaultError(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: widget.width,
      height: widget.height,
      color: theme.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.picture_as_pdf,
        color: theme.colorScheme.onSurfaceVariant,
        size: 32,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _thumbnailFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return widget.placeholder ??
              CommonShimmer(
                child: SizedBox(width: widget.width, height: widget.height),
              );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return widget.errorBuilder?.call(context) ?? _defaultError(context);
        }
        return Image.memory(
          snapshot.data!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          gaplessPlayback: true,
        );
      },
    );
  }
}
