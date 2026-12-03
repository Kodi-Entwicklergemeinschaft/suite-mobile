import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class TemplateCLoader extends StatelessWidget {
  final double size;
  final Color? color;
  final double borderRadius;
  final double? height;
  final bool dimBackground;
  final bool compact;

  const TemplateCLoader({
    super.key,
    this.size = 40.0,
    this.color,
    this.borderRadius = 0,
    this.height,
    this.dimBackground = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;

    if (compact) {
      return SpinKitFadingCircle(color: resolvedColor, size: size);
    }

    return Container(
      height: height ?? MediaQuery.of(context).size.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: dimBackground
            ? Colors.black.withValues(alpha: 0.05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Center(
        child: SpinKitFadingCircle(color: resolvedColor, size: size),
      ),
    );
  }
}
