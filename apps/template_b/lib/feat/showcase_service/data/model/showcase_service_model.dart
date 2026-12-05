import 'package:common_components/common_components.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

class ShowcaseServiceModel {
  final String id;
  final String title;
  final String? image;
  final String? description;
  final ShowcaseMode? mode;
  final List<ShowcaseAccordionModel> accordions;
  final ShowcaseAppLinkModel? appStore;
  final ShowcaseAppLinkModel? playStore;

  const ShowcaseServiceModel({
    required this.id,
    required this.title,
    this.image,
    this.description,
    required this.mode,
    required this.accordions,
    this.appStore,
    this.playStore,
  });

  factory ShowcaseServiceModel.fromAction({
    required String id,
    required String title,
    String? image,
    String? description,
    required ActionResponseModel action,
  }) {
    return ShowcaseServiceModel(
      id: id,
      title: title,
      image: image,
      description: description,
      mode: ShowcaseMode.fromValue(action.mode),
      accordions: action.accordions ?? [],
      appStore: action.appStore,
      playStore: action.playStore,
    );
  }
}
