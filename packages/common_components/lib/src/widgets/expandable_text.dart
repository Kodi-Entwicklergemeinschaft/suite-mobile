import 'package:flutter/material.dart';
import 'package:locale/localizations.dart';
import 'common_text.dart';

class ExpandableText extends StatefulWidget {
  final String text;
  final int collapsedMaxLines;
  final TextStyle? textStyle;
  final Color? linkColor;

  const ExpandableText(
    this.text, {
    super.key,
    this.collapsedMaxLines = 4,
    this.textStyle,
    this.linkColor,
  });

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final linkColor = widget.linkColor ?? Theme.of(context).colorScheme.primary;
    final defaultStyle = DefaultTextStyle.of(context).style;
    final resolvedStyle = defaultStyle.merge(widget.textStyle);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: resolvedStyle),
          maxLines: widget.collapsedMaxLines,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: constraints.maxWidth);
        final isOverflowing = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CommonText(
              titleText: widget.text,
              textStyle: widget.textStyle,
              maxLines: _expanded ? null : widget.collapsedMaxLines,
              overflow:
                  _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              softWrap: true,
            ),
            if (isOverflowing)
              Semantics(
                button: true,
                label: _expanded ? 'showLess'.tr : 'showMore'.tr,
                child: GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CommonText(
                      titleText: _expanded ? 'showLess'.tr : 'showMore'.tr,
                      textStyle:
                          (widget.textStyle ?? const TextStyle()).copyWith(
                        color: linkColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
