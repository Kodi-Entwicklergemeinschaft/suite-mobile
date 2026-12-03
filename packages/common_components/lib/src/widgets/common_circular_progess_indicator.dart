import 'package:flutter/material.dart';
import 'package:locale/locale.dart';

class CommonCircularProgessIndicator extends StatelessWidget {
  const CommonCircularProgessIndicator({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'loading_label'.tr,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Center(
          child: CircularProgressIndicator(
            color: color ?? Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
