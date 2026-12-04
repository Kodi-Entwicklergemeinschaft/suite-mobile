import 'package:flutter/material.dart';

/// Joins a screen's `description` entries into a single HTML string for
/// [HtmlContentWidget] — each entry becomes its own paragraph so multi-entry
/// descriptions still read as separate lines once rendered.
///
/// The backend embeds literal `\n` characters inside its HTML (e.g. between
/// `<b>`/`<i>` tags) to mark line breaks, but HTML collapses `\n` to
/// whitespace rather than breaking the line — so each one is converted to
/// `<br>` before wrapping.
///
/// Entries that already contain block tags (the CMS editor emits one `<div>`
/// per line) are not wrapped in `<p>`: a `<div>` inside a `<p>` is invalid, so
/// the parser closes the `<p>` early and leaves a stray empty paragraph that
/// shows up as an extra gap. They are also left unwrapped in a `<div>`: the CMS
/// sends the first line bare (`<b>Title</b><div>…`), and nesting it inside a
/// wrapper stops [HtmlContentWidget] from giving that line its own block, which
/// swallows the blank line after it.
String joinDescriptionAsHtml(List<String> description) {
  final blockTag = RegExp(r'<(div|p|ul|ol|h[1-6])[\s>]', caseSensitive: false);
  return description.map((line) {
    final html = line.replaceAll('\n', '<br>');
    return blockTag.hasMatch(html) ? html : '<p>$html</p>';
  }).join();
}

Color descriptionLinkColor(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? const Color(0xFFE0E0E0)
      : theme.primaryColor;
}
