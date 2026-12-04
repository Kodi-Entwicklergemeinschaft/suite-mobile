import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/parking/domain/usecases/get_parking_spaces_usecase.dart';
import 'package:template_b/feat/parking/state/parking_state.dart';

final parkingControllerProvider =
    NotifierProvider.autoDispose<ParkingController, ParkingState>(
      ParkingController.new,
    );

class ParkingController extends Notifier<ParkingState> {
  @override
  ParkingState build() => const ParkingState();

  Future<void> loadParkingSpaces() async {
    state = state.copyWith(isLoading: true, hasError: false);
    final result = await ref
        .read(getParkingSpacesUseCaseProvider)
        .call(const NoParams());
    result.fold(
      (error) {
        debugPrint('ParkingController: error loading parking spaces: $error');
        state = state.copyWith(isLoading: false, hasError: true);
      },
      (spots) => state = state.copyWith(
        spots: spots,
        isLoading: false,
        hasError: false,
      ),
    );
  }

  Future<void> refresh() => loadParkingSpaces();
}
