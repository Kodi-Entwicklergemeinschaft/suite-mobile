import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:template_b/feat/showcase_service/data/model/showcase_service_model.dart';

class ShowcaseScreen extends StatelessWidget {
  final ShowcaseServiceModel service;

  const ShowcaseScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return CommonShowcaseScreen(
      title: service.title,
      imageUrl: service.image,
      description: service.description,
      mode: service.mode,
      accordions: service.accordions,
      appStore: service.appStore,
      playStore: service.playStore,
    );
  }
}
