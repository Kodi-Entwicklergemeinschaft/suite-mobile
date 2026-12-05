import 'package:network/network.dart';

/// One occurrence of a recurring listing's upcoming dates array.
class ListingUpcomingDateModel extends BaseModel<ListingUpcomingDateModel> {
  final String? startDate;
  final String? endDate;

  ListingUpcomingDateModel({this.startDate, this.endDate});

  @override
  ListingUpcomingDateModel fromJson(Map<String, dynamic> json) {
    return ListingUpcomingDateModel(
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {'startDate': startDate, 'endDate': endDate};
}
