import 'package:flutter/widgets.dart';

/// Reference size the phone screens were designed against.
const Size phoneDesignSize = Size(375, 812);

/// Reference size used on tablets.
///
/// Scaling an iPad from [phoneDesignSize] stretches `.w` (~2.75x on a 13"
/// iPad) far more than `.h` (~1.7x), so fixed-height rows overflow and cards
/// distort. A tablet-proportioned reference keeps both factors about equal
/// (~1.34x on a 13" iPad) and preserves the designed proportions.
const Size tabletDesignSize = Size(768, 1024);

/// Devices whose shortest side reaches this width are treated as tablets.
const double tabletShortestSide = 600;

/// The ScreenUtil design size for the current device.
Size designSizeFor(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide
    ? tabletDesignSize
    : phoneDesignSize;
