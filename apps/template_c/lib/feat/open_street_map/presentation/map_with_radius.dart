import 'dart:async';
import 'dart:math' as math;

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/feat/open_street_map/controller/map_with_radius_controller.dart';
import 'package:template_c/feat/open_street_map/params/map_with_radius_params.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/feat/open_street_map/presentation/custom_name_map_marker.dart';

class OpenStreetMapWithRadius extends BaseStatefulWidget {
  final MapWithRadiusParams mapWithRadiusParams;
  const OpenStreetMapWithRadius({super.key, required this.mapWithRadiusParams});

  @override
  ConsumerState<OpenStreetMapWithRadius> createState() =>
      _OpenStreetMapWithRadiusState();
}

class _OpenStreetMapWithRadiusState
    extends BaseStatefulWidgetState<OpenStreetMapWithRadius>
    with SingleTickerProviderStateMixin {
  MapController mapController = MapController();
  late AnimationController _zoomAnimController;
  Timer? sliderDebounce;
  bool _isMapReady = false;

  Size _mapSize = Size.zero;

  EdgeInsets get _radiusCardMargin =>
      widget.mapWithRadiusParams.radiusCardMargin ??
      EdgeInsets.fromLTRB(6.w, 0, 6.w, 6.h);

  final GlobalKey _radiusCardKey = GlobalKey();

  double _radiusCardHeightPx = 160;
  bool _radiusCardFixed = false;

  LatLng _visualCenter(LatLng target, double zoom) {
    const crs = Epsg3857();
    final verticalOffsetPx =
        (_radiusCardMargin.bottom + _radiusCardHeightPx) / 2;
    final targetPoint = crs.latLngToOffset(target, zoom);
    return crs.offsetToLatLng(targetPoint + Offset(0, verticalOffsetPx), zoom);
  }

  void _measureRadiusCard() {
    final renderBox =
        _radiusCardKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final measuredHeight = renderBox.size.height;
    if (_radiusCardFixed &&
        (measuredHeight - _radiusCardHeightPx).abs() < 0.5) {
      return;
    }
    _radiusCardHeightPx = measuredHeight;

    if (_isMapReady) {
      final state = ref.read(mapWithRadiusProvider);
      final zoom = _zoomForRadiusKm(state.radiusKm);
      mapController.move(
        _visualCenter(widget.mapWithRadiusParams.selectedLatLong, zoom),
        zoom,
      );
    }

    if (!_radiusCardFixed && mounted) {
      setState(() => _radiusCardFixed = true);
    }
  }

  static const List<int> _radiusSteps = [
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    20,
    30,
    40,
    50,
    75,
    100,
    150,
    200,
  ];

  static const double _circleFillFraction = 0.5;

  static const double _equatorMetersPerPixelAtZoomZero = 156543.03392;

  double _zoomForRadiusKm(double radiusKm) {
    final shortestSide = _mapSize.shortestSide;
    if (shortestSide <= 0) return 12;

    final lat = widget.mapWithRadiusParams.selectedLatLong.latitude;
    final targetRadiusPx = (shortestSide * _circleFillFraction) / 2;
    final metersPerPixelAtZoomZero =
        _equatorMetersPerPixelAtZoomZero * math.cos(lat * math.pi / 180);
    final radiusMeters = radiusKm * 1000;

    final zoom =
        math.log(targetRadiusPx * metersPerPixelAtZoomZero / radiusMeters) /
        math.ln2;
    return zoom.clamp(2.0, 18.0);
  }

  @override
  void initState() {
    super.initState();
    _zoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(mapWithRadiusProvider.notifier)
          .setRadiusKm(widget.mapWithRadiusParams.initialRadiusKm);
    });
  }

  @override
  void dispose() {
    sliderDebounce?.cancel();
    _zoomAnimController.dispose();
    super.dispose();
  }

  Animation<double>? _zoomAnimation;

  void _animateToZoom(double targetZoom) {
    if (!_isMapReady) return;

    _zoomAnimController.stop();
    final startZoom = mapController.camera.zoom;

    _zoomAnimation =
        Tween<double>(begin: startZoom, end: targetZoom).animate(
          CurvedAnimation(parent: _zoomAnimController, curve: Curves.easeInOut),
        )..addListener(() {
          mapController.move(
            _visualCenter(
              widget.mapWithRadiusParams.selectedLatLong,
              _zoomAnimation!.value,
            ),
            _zoomAnimation!.value,
          );
        });

    _zoomAnimController.reset();
    _zoomAnimController.forward();
  }

  @override
  void didUpdateWidget(covariant OpenStreetMapWithRadius oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldCenter = oldWidget.mapWithRadiusParams.selectedLatLong;
    final newCenter = widget.mapWithRadiusParams.selectedLatLong;
    if (oldCenter != newCenter && _isMapReady) {
      final state = ref.read(mapWithRadiusProvider);
      final zoom = _zoomForRadiusKm(state.radiusKm);
      mapController.move(_visualCenter(newCenter, zoom), zoom);
    }
  }

  /// Dark-mode filter for OSM tiles: greyscale, invert, then tint towards
  /// the app's navy so land is dark, labels are light and there is no green;
  /// water keeps a slight blue so rivers and lakes stay visible.
  static const ColorFilter _navyDarkMapFilter = ColorFilter.matrix(<double>[
    -0.1843, -0.6199, -0.0626, 0, 239.71, // R
    -0.4210, -0.6088, 0.1785, 0, 248.08, // G
    -0.7788, -0.6015, 0.5393, 0, 261.66, // B
    0, 0, 0, 1, 0, // A
  ]);

  Color _trackTint(BuildContext context) =>
      Color.lerp(Theme.of(context).colorScheme.primary, Colors.white, .8)!;

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(mapWithRadiusProvider.notifier);
    final state = ref.watch(mapWithRadiusProvider);
    final borderRadius = widget.mapWithRadiusParams.borderRadius ?? 8.r;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureRadiusCard();
    });

    return Container(
      height: widget.mapWithRadiusParams.height,
      width: widget.mapWithRadiusParams.width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          fit: StackFit.loose,
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _mapSize = constraints.biggest;
                  final initialZoom = _zoomForRadiusKm(
                    widget.mapWithRadiusParams.initialRadiusKm,
                  );

                  return FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: _visualCenter(
                        widget.mapWithRadiusParams.selectedLatLong,
                        initialZoom,
                      ),
                      initialZoom: initialZoom,
                      onMapReady: () {
                        setState(() {
                          _isMapReady = true;
                        });
                      },
                      interactionOptions: const InteractionOptions(
                        flags:
                            InteractiveFlag.drag |
                            InteractiveFlag.flingAnimation,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.template_c',
                        // Keep tiles from previous zoom visible while new ones load
                        keepBuffer: 5,
                        panBuffer: 3,
                        // Placeholder while tiles load; in dark mode the OSM
                        // tiles get the navy filter (no dark tile API).
                        tileBuilder: (context, tileWidget, tile) {
                          if (!tile.readyToDisplay) {
                            return Container(
                              color: context.templateColors.chipBg,
                            );
                          }
                          return isDark
                              ? ColorFiltered(
                                  colorFilter: _navyDarkMapFilter,
                                  child: tileWidget,
                                )
                              : tileWidget;
                        },
                        errorTileCallback: (tile, error, stackTrace) {
                          debugPrint('Tile error: $error');
                        },
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            height: 60.h,
                            width: 51.w,
                            point: widget.mapWithRadiusParams.selectedLatLong,
                            child: CustomNameMapMarker(
                              name:
                                  widget.mapWithRadiusParams.userName
                                      ?.substring(0, 2)
                                      .toUpperCase() ??
                                  'G',
                              backgroundColor: Color.fromRGBO(42, 42, 42, 1),
                            ),
                          ),
                        ],
                      ),
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: widget.mapWithRadiusParams.selectedLatLong,
                            radius: state.radiusKm * 1000,
                            useRadiusInMeter: true,
                            borderColor: Colors.blueAccent,
                            color: Colors.blueAccent.withValues(alpha: 0.1),
                            borderStrokeWidth: 2.w,
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),

            if (widget.mapWithRadiusParams.topRightAction != null)
              Positioned(
                top: 10.h,
                right: 10.w,
                child: widget.mapWithRadiusParams.topRightAction!,
              ),

            // --- BOTTOM RADIUS CONTROL CARD ---
            Positioned(
              bottom: _radiusCardMargin.bottom,
              left: _radiusCardMargin.left,
              right: _radiusCardMargin.right,
              child: Container(
                key: _radiusCardKey,
                height: _radiusCardFixed ? _radiusCardHeightPx : null,
                padding:
                    widget.mapWithRadiusParams.radiusCardPadding ??
                    EdgeInsets.only(
                      top: 20.h,
                      right: 24.w,
                      bottom: 13.h,
                      left: 24.w,
                    ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.r),
                  color: Theme.of(context).scaffoldBackgroundColor,
                  border: Border.all(
                    color: context.templateColors.stroke,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Label Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CommonText(
                          titleText: 'perimeter'.tr,
                          textStyle: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 17.sp * 0.02,
                          ),
                        ),
                        Row(
                          children: [
                            CommonText(
                              titleText: '${state.radiusKm.toInt()} km',
                              textAlign: TextAlign.right,
                              textStyle: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 14.sp * 0.02,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            CommonImage(
                              imagePath: "assets/svg/location.svg",
                              width: 14.sp,
                              height: 14.sp,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                      ],
                    ),

                    SizedBox(
                      height:
                          widget.mapWithRadiusParams.radiusCardSpacing ?? 14.h,
                    ),

                    // Slider
                    SizedBox(
                      height: 24.h,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4.h,
                          // Solid light tint of the brand colour (#D0E5FB in
                          // the design), same in light and dark mode.
                          activeTrackColor: _trackTint(context),
                          inactiveTrackColor: _trackTint(context),
                          thumbColor: Theme.of(context).colorScheme.primary,
                          thumbShape: RoundRectSliderThumbShape(
                            aspectRatio: 42.w / 24.h,
                            enabledThumbRadius: 12.h,
                          ),
                          trackShape: const FullWidthSliderTrackShape(),
                          overlayShape: SliderComponentShape.noOverlay,
                          overlayColor: Colors.transparent,
                        ),
                        child: Slider(
                          value: _radiusSteps
                              .indexOf(state.radiusKm.toInt())
                              .toDouble(),
                          min: 0,
                          max: (_radiusSteps.length - 1).toDouble(),
                          divisions: null,
                          onChanged: (value) {
                            final index = value.round();
                            final km = _radiusSteps[index].toDouble();

                            // Update UI immediately
                            controller.setRadiusKm(km);
                            widget.mapWithRadiusParams.onRadiusChanged?.call(
                              km,
                            );

                            // Debounce zoom animation
                            sliderDebounce?.cancel();
                            sliderDebounce = Timer(
                              const Duration(milliseconds: 100),
                              () {
                                _animateToZoom(_zoomForRadiusKm(km));
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullWidthSliderTrackShape extends RoundedRectSliderTrackShape {
  const FullWidthSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 4.0;
    final trackLeft = offset.dx;
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    final trackWidth = parentBox.size.width;
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }
}

class RoundRectSliderThumbShape extends SliderComponentShape {
  final double enabledThumbRadius;
  final double aspectRatio;

  const RoundRectSliderThumbShape({
    this.enabledThumbRadius = 10.0,
    this.aspectRatio = 1.0,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size.fromRadius(enabledThumbRadius);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    final paint = Paint()
      ..color = sliderTheme.thumbColor ?? Colors.blue
      ..style = PaintingStyle.fill;

    final halfWidth = enabledThumbRadius * aspectRatio;
    final clampedCenterX = center.dx.clamp(
      halfWidth,
      parentBox.size.width - halfWidth,
    );

    // This creates the rectangle with rounded corners
    final RRect rect = RRect.fromLTRBR(
      clampedCenterX - halfWidth,
      center.dy - enabledThumbRadius,
      clampedCenterX + halfWidth,
      center.dy + enabledThumbRadius,
      Radius.circular(enabledThumbRadius),
    );

    canvas.drawRRect(rect, paint);
  }
}
