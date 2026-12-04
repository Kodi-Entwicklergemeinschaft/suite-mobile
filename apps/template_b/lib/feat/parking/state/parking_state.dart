import 'package:template_b/feat/parking/data/models/parking_spot_model.dart';

class ParkingState {
  final List<ParkingSpotModel> spots;
  final bool isLoading;
  final bool hasError;

  const ParkingState({
    this.spots = const [],
    this.isLoading = true,
    this.hasError = false,
  });

  ParkingState copyWith({
    List<ParkingSpotModel>? spots,
    bool? isLoading,
    bool? hasError,
  }) {
    return ParkingState(
      spots: spots ?? this.spots,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
    );
  }
}
