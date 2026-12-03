import 'package:flutter/material.dart';
import 'common_text.dart';

class CommonChecklistTile extends StatelessWidget {
  final bool value;
  final String text;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? checkColor;
  final Color? checkBoxFillColor;
  final Color? borderColor;
  final Color? tickColor;

  const CommonChecklistTile({
    super.key,
    required this.value,
    required this.text,
    required this.onTap,
    this.backgroundColor,
    this.textColor,
    this.checkColor,
    this.checkBoxFillColor,
    this.borderColor,
    this.tickColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? Theme.of(context).colorScheme.surface;
    final txtColor = textColor ?? Theme.of(context).colorScheme.onSurface;
    final chkColor = checkColor ?? Theme.of(context).colorScheme.primary;
    final fillColor = checkBoxFillColor ?? chkColor;
    final bdrColor = borderColor ?? Theme.of(context).colorScheme.primary;
    // Defaults to onPrimary (not chkColor) — chkColor is also the fill
    // color when checked, so a tick using that same color would be
    // invisible against its own background.
    final tckColor = tickColor ?? Theme.of(context).colorScheme.onPrimary;

    return Semantics(
      button: true,
      label: text,
      selected: value,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: _checkbox(chkColor, fillColor, bdrColor, tckColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CommonText(
                  titleText: text,
                  textAlign: TextAlign.start,
                  softWrap: true,
                  textStyle: TextStyle(
                    color: txtColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _checkbox(
    Color checkColor,
    Color fillColor,
    Color borderColor,
    Color tickColor,
  ) {
    return Container(
      height: 22,
      width: 22,
      decoration: BoxDecoration(
        color: value ? fillColor : Colors.transparent,
        border: Border.all(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: value ? Icon(Icons.check, size: 16, color: tickColor) : null,
    );
  }
}
