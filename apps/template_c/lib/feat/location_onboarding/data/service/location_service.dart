import 'package:flutter/material.dart';
import 'package:locale/locale.dart';
import 'package:network/network.dart';
import 'package:template_c/core/constant/api_endpoints.dart';
import 'package:template_c/core/utils/config_mode.dart';
import 'package:template_c/feat/location_onboarding/data/model/request_model/location_preference_request_model.dart';
import 'package:template_c/feat/location_onboarding/data/model/request_model/location_request_model.dart';
import 'package:template_c/feat/location_onboarding/data/model/response_model/location_preference_response_model.dart';
import 'package:template_c/feat/location_onboarding/data/model/response_model/location_response_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final locationServiceProvider = Provider(
  (ref) => LocationService(
    dio: Dio(
      BaseOptions(
        baseUrl: 'https://nominatim.openstreetmap.org',
        headers: {'User-Agent': 'SuiteMobile/1.0'},
      ),
    ),
    apiHelper: ref.watch(apiHelperProvider),
  ),
);

class LocationService {
  final Dio dio;
  final ApiHelper _apiHelper;

  LocationService({required this.dio, required ApiHelper apiHelper})
    : _apiHelper = apiHelper;

  Future<Either<Exception, LocationResponseModel>> getLocation(
    LocationRequestModel params,
  ) async {
    // Offline/demo mode: no location search.
    if (!isLiveMode) return const Right([]);
    try {
      final res = await dio.get(
        '/search?format=json&addressdetails=1&q=${params.name}&countrycodes=de',
      );
      return Right(locationResponseModelFromJsonList(res.data));
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) {
        return Left(Exception('location_search_rate_limited'.tr));
      }
      return Left(Exception(error));
    } catch (error) {
      return Left(Exception(error));
    }
  }

  Future<Either<Exception, LocationItemModel>> getLocationFromCoordinates(
    ReverseGeocodeRequestModel params,
  ) async {
    // Offline/demo mode: echo the coordinates back as a placeholder place
    // instead of calling the reverse-geocoding service.
    if (!isLiveMode) {
      return Right(
        LocationItemModel(
          lat: params.latitude.toString(),
          lon: params.longitude.toString(),
          name: 'Demo location',
          displayName: 'Demo location',
          address: LocationAddress(city: 'Demo location'),
        ),
      );
    }
    try {
      final res = await dio.get(
        '/reverse?format=json&addressdetails=1&lat=${params.latitude}&lon=${params.longitude}',
      );
      final item = locationItemModelFromReverseJson(res.data);
      if (item == null) {
        return Left(Exception('No address found for this location'));
      }
      return Right(item);
    } catch (error) {
      return Left(Exception(error));
    }
  }

  Future<Either<Exception, LocationPreferenceResponseModel>>
  updateLocationPreference(LocationPreferenceRequestModel request) async {
    if (!isLiveMode) return Right(LocationPreferenceResponseModel());
    return _apiHelper.putRequest<LocationPreferenceResponseModel>(
      path: ApiEndpoints.userLocationPreference,
      body: request.toJson(),
      create: () => LocationPreferenceResponseModel(),
    );
  }
}
