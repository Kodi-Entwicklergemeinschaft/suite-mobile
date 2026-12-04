import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

class ServiceScreenState {
  bool isLoading;
  List<ServiceResponseModel> services;
  int pageNumber;
  bool hasNextPage;
  bool showLocalityFilter;

  ServiceScreenState(
    this.isLoading,
    this.services,
    this.pageNumber, {
    this.hasNextPage = true,
    this.showLocalityFilter = false,
  });

  ServiceScreenState copyWith({
    bool? isLoading,
    List<ServiceResponseModel>? services,
    int? pageNumber,
    bool? hasNextPage,
    bool? showLocalityFilter,
  }) {
    return ServiceScreenState(
      isLoading ?? this.isLoading,
      services ?? this.services,
      pageNumber ?? this.pageNumber,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      showLocalityFilter: showLocalityFilter ?? this.showLocalityFilter,
    );
  }
}
