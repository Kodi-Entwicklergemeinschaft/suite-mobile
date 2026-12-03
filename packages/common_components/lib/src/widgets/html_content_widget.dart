import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import 'package:html/parser.dart' as html_parser;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HtmlContentWidget extends StatefulWidget {
  final String? htmlContent;
  final String? fontFamily;
  final EdgeInsets? padding;
  final bool enableExpand;
  final int minLengthToExpand;
  final int truncateLength;
  final String showMoreText;
  final String showLessText;
  final double? fontSize;
  final Color? showMoreColor;
  final TextDecoration? showMoreDecoration;
  final Color? linkColor;
  final TextDecoration? linkDecoration;
  final String? searchQuery;
  final Color? highlightColor;
  final TextAlign textAlign;

  /// Renders the CMS content the way it was authored in the editor: every
  /// `<div>` is its own line, an empty `<div><br></div>` is a blank line,
  /// spaces the editor left inside inline tags (`<b>dein </b><b>Musterstadt</b>`)
  /// are kept, bold/italic/underline survive inside links, and inline
  /// `color:` is used when it is readable on the theme background.
  /// Off by default — the default flow-together behaviour is relied on by
  /// other screens.
  final bool preserveCmsFormatting;

  final FontWeight? fontWeight;

  const HtmlContentWidget({
    super.key,
    this.htmlContent,
    this.fontFamily,
    this.padding,
    this.enableExpand = true,
    this.minLengthToExpand = 300,
    this.truncateLength = 300,
    this.showMoreText = 'Show More',
    this.showLessText = 'Show Less',
    this.fontSize,
    this.showMoreColor,
    this.showMoreDecoration,
    this.linkColor,
    this.linkDecoration,
    this.searchQuery,
    this.highlightColor,
    this.fontWeight,
    this.textAlign = TextAlign.left,
    this.preserveCmsFormatting = false,
  });

  @override
  State<HtmlContentWidget> createState() => _HtmlContentWidgetState();
}

class _HtmlContentWidgetState extends State<HtmlContentWidget> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = false;
  }

  String stripHtmlTags(String htmlString) {
    final document = html_parser.parse(htmlString);
    return document.body?.text ?? "";
  }

  String _applySearchHighlight(String html) {
    final query = widget.searchQuery;
    if (query == null || query.isEmpty) return html;
    final escaped = RegExp.escape(query);
    return html.replaceAllMapped(
      RegExp(escaped, caseSensitive: false),
      (match) => '<mark>${match.group(0)}</mark>',
    );
  }

  String _sanitizeHtml(String html) {
    if (widget.preserveCmsFormatting) {
      return _sanitizeHtmlPreservingFormatting(html);
    }
    // Raw `\n` characters (as opposed to explicit `<br>` tags) come straight
    // from CMS content that wasn't routed through a `\n` → `<br>` conversion
    // step. flutter_html doesn't collapse these the way a browser would, so
    // left as-is they render as extra line breaks — and a run of consecutive
    // newlines renders as one break per newline instead of a single gap.
    // Collapse any run of newlines (and the whitespace around it) to exactly
    // one `<br>` before further processing.
    final withBreaks = html.replaceAll(RegExp(r'\s*\n+\s*'), '<br>');
    final withoutEmptyParagraphs = withBreaks.replaceAll(
      RegExp(r'<p>(\s|&nbsp;)*<\/p>', caseSensitive: false),
      '',
    );
    // The CMS also sends explicit empty-line markers as a `<div>` wrapping
    // nothing but a `<br>` (plus formatting tags like `<b>`/`<i>` around it)
    // instead of a blank `<p>` — e.g. `<div><b><br></b></div>`. Each one is a
    // block-level element, so left in place it renders as its own line box
    // on top of the `<br>` it wraps, doubling the gap it was meant to add.
    // Strip the wrapper and keep just the `<br>` so it collapses to a single
    // line break like the plain-`<br>` case above.
    return withoutEmptyParagraphs.replaceAllMapped(
      RegExp(
        r'<div>((?:\s|<b>|<\/b>|<i>|<\/i>|<strong>|<\/strong>|<em>|<\/em>)*<br\s*\/?>(?:\s|<\/b>|<\/i>|<\/strong>|<\/em>)*)<\/div>',
        caseSensitive: false,
      ),
      (_) => '<br>',
    );
  }

  /// Keeps the author's line structure (see [HtmlContentWidget.preserveCmsFormatting]).
  String _sanitizeHtmlPreservingFormatting(String html) {
    // Raw `\n` is just an editor artefact between tags; real line breaks are
    // `<div>`/`<br>`/`<p>`.
    final withoutNewlines = html
        .replaceAll(RegExp(r'\s*\n+\s*'), ' ')
        // The CMS sends the first line bare (`<b>Title</b><div>…`) and every
        // later line as a `<div>`. A bare run in front of a block collapses
        // into it, swallowing its line break and the blank line after it, so
        // give it a `<div>` of its own like the other lines.
        .replaceFirstMapped(
          RegExp(r'^((?:(?!<div)[\s\S])+?)(?=<div)', caseSensitive: false),
          (m) => m.group(1)!.trim().isEmpty
              ? m.group(1)!
              : '<div>${m.group(1)}</div>',
        )
        // An empty editor line is `<div><b><br></b></div>`. Inside a block a
        // lone `<br>` renders as two line heights, and a plain/non-breaking
        // space collapses to nothing, so use a zero-width space to get
        // exactly one blank line per Enter.
        .replaceAllMapped(
          RegExp(
            r'<div>(?:\s|<(?:b|i|u|strong|em|span)>)*<br\s*\/?>(?:\s|<\/(?:b|i|u|strong|em|span)>)*<\/div>',
            caseSensitive: false,
          ),
          (_) => '<div>&#8203;</div>',
        );
    final formatted = _mergeAdjacentInlineTags(
      _moveFormattingOutOfLinks(_dropUnreadableInlineColors(withoutNewlines)),
    );
    // flutter_html trims whitespace at the edge of an inline element, which
    // glues words together when the CMS splits a phrase across tags
    // (`<b>dein </b><i>Musterstadt</i>`). Hoist that whitespace out of the tag.
    return formatted.replaceAllMapped(
      RegExp(r'(\s+)(<\/(?:b|i|u|strong|em|span)>)', caseSensitive: false),
      (m) => '${m.group(2)}&nbsp;',
    );
  }

  static const _formatTags = 'b|i|u|s|strike|del|strong|em';

  /// `<u>one </u><u>two</u>` -> `<u>one two</u>`. The CMS splits a phrase into
  /// one tag per run; joined, the space sits mid-text instead of at a tag
  /// edge, so it is neither trimmed nor pushed outside the formatting.
  String _mergeAdjacentInlineTags(String html) {
    final adjacent = RegExp(
      '<\\/($_formatTags)>(\\s*)<\\1>',
      caseSensitive: false,
    );
    var out = html;
    for (var prev = ''; prev != out;) {
      prev = out;
      out = out.replaceAllMapped(adjacent, (m) => m.group(2)!);
    }
    return out;
  }

  /// `<a><b>x</b></a>` -> `<b><a>x</a></b>`. flutter_html drops the style of a
  /// tag nested inside a link, so a bold/italic/underlined link lost it.
  String _moveFormattingOutOfLinks(String html) {
    final wrapped = RegExp(
      '(<a\\b[^>]*>)\\s*<($_formatTags)>((?:(?!<\\/\\2>)[\\s\\S])*)<\\/\\2>\\s*(<\\/a>)',
      caseSensitive: false,
    );
    var out = html;
    for (var prev = ''; prev != out;) {
      prev = out;
      out = out.replaceAllMapped(
        wrapped,
        (m) =>
            '<${m.group(2)}>${m.group(1)}${m.group(3)}${m.group(4)}</${m.group(2)}>',
      );
    }
    return out;
  }

  /// Lowest contrast ratio (against the theme background) at which an inline
  /// colour from the CMS is still used. Below it the text would be close to
  /// invisible — e.g. the editor's black on the dark theme — so it falls back
  /// to the theme's own text colour instead.
  static const _minInlineColorContrast = 2.0;

  /// Honours inline `color:` from the CMS unless it can't be read on the
  /// current theme background. Values that can't be parsed are dropped too.
  String _dropUnreadableInlineColors(String html) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    return html.replaceAllMapped(
      RegExp(r'(?<![-\w])color\s*:\s*([^;"\x27]+);?', caseSensitive: false),
      (m) {
        final color = _parseCssColor(m.group(1)!.trim());
        final readable = color != null &&
            _contrast(color, background) >= _minInlineColorContrast;
        return readable ? m.group(0)! : '';
      },
    );
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  /// `rgb()/rgba()` and `#rgb`/`#rrggbb` — the forms the CMS editor emits.
  static Color? _parseCssColor(String value) {
    final v = value.toLowerCase();
    final fn = RegExp(r'^rgba?\(\s*(\d+)\D+(\d+)\D+(\d+)').firstMatch(v);
    if (fn != null) {
      return Color.fromARGB(
        255,
        int.parse(fn.group(1)!).clamp(0, 255),
        int.parse(fn.group(2)!).clamp(0, 255),
        int.parse(fn.group(3)!).clamp(0, 255),
      );
    }
    final hex = RegExp(r'^#([0-9a-f]{3}|[0-9a-f]{6})$').firstMatch(v)?.group(1);
    if (hex == null) return null;
    final full = hex.length == 3 ? hex.split('').map((c) => c + c).join() : hex;
    return Color(0xFF000000 | int.parse(full, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.htmlContent == null || widget.htmlContent!.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    // Display truncated content if not expanded — only when expand/collapse
    // is actually enabled; with enableExpand: false the full content always
    // renders (there'd be no way to see the rest otherwise).
    final sanitized = _sanitizeHtml(widget.htmlContent!);
    final displayContent = widget.enableExpand && !_isExpanded && _canExpand()
        ? '${sanitized.substring(0, sanitized.length > widget.truncateLength ? widget.truncateLength : sanitized.length)}...'
        : sanitized;
    final highlightedContent = _applySearchHighlight(displayContent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: widget.padding ?? EdgeInsets.zero,
          child: Html(
            shrinkWrap: true,
            data: highlightedContent,
            style: {
              // The blanket colour would override inline `color:` from the CMS;
              // with preserveCmsFormatting the body colour is inherited instead.
              if (!widget.preserveCmsFormatting)
                "*": Style(
                  color: Theme.of(context).textTheme.bodyLarge?.color ??
                      Theme.of(context).colorScheme.onSurface,
                ),
              "body": Style(
                fontSize: FontSize((widget.fontSize ?? 13.sp) + 2),
                fontWeight: widget.fontWeight,
                color: Theme.of(context).textTheme.bodyLarge?.color,
                textAlign: widget.textAlign,
                backgroundColor: Colors.transparent,
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
              ),
              "a": Style(
                color: widget.linkColor ?? Theme.of(context).primaryColor,
                textDecoration:
                    widget.linkDecoration ?? TextDecoration.underline,
                textDecorationColor:
                    widget.linkColor ?? Theme.of(context).primaryColor,
              ),
              "b": Style(fontWeight: FontWeight.bold),
              "strong": Style(fontWeight: FontWeight.bold),
              "mark": Style(
                backgroundColor:
                    widget.highlightColor ?? const Color(0x80FFEB3B),
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              "hr": Style(margin: Margins.symmetric(vertical: 8)),
              "figure": Style(margin: Margins.zero, padding: HtmlPaddings.zero),
              // The CMS sends a multi-`<div>` description as one `<div>`
              // per phrase (e.g. `<div>Egal, ob zu Hause </div><div>oder zu
              // Besuch, dein </div>...`) meant to read as a single wrapped
              // paragraph — but `<div>` is block-level by default, so each
              // one broke onto its own forced line instead of flowing into
              // the next, regardless of the actual screen width. Treat it
              // as inline so consecutive divs flow together like plain
              // text and wrap naturally at the container edge.
              "div": Style(
                display: widget.preserveCmsFormatting
                    ? Display.block
                    : Display.inline,
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
              ),
            },
            extensions: [
              TagExtension(
                tagsToExtend: {"img"},
                builder: (extensionContext) {
                  final src = extensionContext.attributes['src'];
                  if (src == null || src.isEmpty)
                    return const SizedBox.shrink();
                  final screenWidth = MediaQuery.of(
                    extensionContext.buildContext!,
                  ).size.width;
                  final imageHeight = screenWidth * 9 / 16;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      src,
                      width: screenWidth,
                      height: imageHeight,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  );
                },
              ),
            ],
            onLinkTap: (url, attributes, element) async {
              if (url == null) return;
              await launchUrl(Uri.parse(url), mode: LaunchMode.platformDefault);
            },
          ),
        ),
        if (widget.enableExpand && _canExpand()) ...[
          SizedBox(height: 8),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              child: Text(
                _isExpanded ? widget.showLessText : widget.showMoreText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: widget.showMoreColor ?? theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  decoration: widget.showMoreDecoration,
                  decorationColor:
                      widget.showMoreColor ?? theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  bool _canExpand() {
    return widget.htmlContent != null &&
        widget.htmlContent!.length > widget.minLengthToExpand;
  }
}
