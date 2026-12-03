import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class CommonSwitchToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;

  /// Thumb color while on. Null keeps the default white thumb; pass a dark
  /// color when [activeColor] is white/light. The off thumb stays white.
  final Color? thumbColor;
  final double? scale;

  const CommonSwitchToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
    this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CupertinoSwitch(
      applyTheme: true,
      value: value,
      onChanged: onChanged,
      // Null keeps the theme-derived track color, as before.
      activeTrackColor: activeColor,
      thumbColor: thumbColor,
      inactiveThumbColor: thumbColor != null ? CupertinoColors.white : null,
    );
  }
}
