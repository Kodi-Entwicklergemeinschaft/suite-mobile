import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/feat/parking/controller/parking_controller.dart';
import 'package:template_b/feat/parking/data/models/parking_spot_model.dart';
import 'package:template_b/feat/parking/state/parking_state.dart';
import 'package:template_b/routes/app_routes.dart';

// geo: URI opens the native maps app on both Android and iOS
Uri _mapsUri(double lat, double lng, String label) =>
    Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)');

const _freeColor = Color(0xFF2E9B4E);

class ParkingScreen extends BaseStatefulWidget {
  /// AppBar title forwarded from the card/tab that opened this screen.
  final String? title;

  const ParkingScreen({super.key, this.title});

  @override
  String get screenName => AppRouteConstants.parking.name;

  @override
  ConsumerState<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends BaseStatefulWidgetState<ParkingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(parkingControllerProvider.notifier).loadParkingSpaces();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(parkingControllerProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: CommonAppBar(title: widget.title ?? 'parking'.tr),
      body: _buildBody(state, accent),
    );
  }

  Widget _buildBody(ParkingState state, Color accent) {
    if (state.isLoading) {
      return const CommonCircularProgessIndicator();
    }

    if (state.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommonText(
              titleText: 'no_parking_data_text'.tr,
              textStyle: TextStyle(fontSize: 16.sp),
            ),
            SizedBox(height: 16.h),
            OutlinedButton(
              onPressed: () =>
                  ref.read(parkingControllerProvider.notifier).refresh(),
              child: Text('retryButton'.tr),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(parkingControllerProvider.notifier).refresh(),
      child: state.spots.isEmpty
          ? ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: Center(
                    child: CommonText(
                      titleText: 'no_parking_data_text'.tr,
                      textStyle: TextStyle(fontSize: 16.sp),
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
              itemCount: state.spots.length,
              itemBuilder: (context, index) {
                final spot = state.spots[index];
                return _ParkingSpotCard(
                  spot: spot,
                  accent: accent,
                  showDivider: index != state.spots.length - 1,
                  onOpenMaps: () => ref
                      .read(launcherHandler)
                      .launch(_mapsUri(spot.lat, spot.lng, spot.name)),
                );
              },
            ),
    );
  }
}

class _ParkingSpotCard extends StatelessWidget {
  final ParkingSpotModel spot;
  final Color accent;
  final bool showDivider;
  final VoidCallback onOpenMaps;

  const _ParkingSpotCard({
    required this.spot,
    required this.accent,
    required this.showDivider,
    required this.onOpenMaps,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final freeFraction = spot.totalSlots > 0
        ? spot.availableSlots / spot.totalSlots
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: CommonText(
            titleText: spot.name,
            textStyle: TextStyle(
              color: accent,
              fontSize: 22.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CommonText(
              titleText: 'parking_free'.tr,
              textStyle: TextStyle(fontSize: 18.sp, color: onSurface),
            ),
            CommonText(
              titleText: '${spot.availableSlots}',
              textStyle: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
                color: _freeColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CommonText(
              titleText: 'parking_total'.tr,
              textStyle: TextStyle(fontSize: 18.sp, color: onSurface),
            ),
            CommonText(
              titleText: '${spot.totalSlots}',
              textStyle: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: onSurface,
              ),
            ),
          ],
        ),
        SizedBox(height: 14.h),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return ClipRRect(
              borderRadius: BorderRadius.circular(25.r),
              child: SizedBox(
                height: 14.h,
                width: w,
                child: Stack(
                  children: [
                    Container(color: Colors.red[400]),
                    if (freeFraction > 0)
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: w * freeFraction,
                          child: Container(color: _freeColor),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        SizedBox(height: 14.h),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onOpenMaps,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: accent, width: 1.5),
              shape: const StadiumBorder(),
              padding: EdgeInsets.symmetric(vertical: 14.h),
            ),
            child: CommonText(
              titleText: 'open_maps'.tr,
              textStyle: TextStyle(
                color: accent,
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        SizedBox(height: 14.h),
        if (showDivider) Divider(color: accent, thickness: 1),
      ],
    );
  }
}
