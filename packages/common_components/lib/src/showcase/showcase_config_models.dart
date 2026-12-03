enum ShowcaseMode {
  accordion('accordion'),
  appLinks('app_links');

  final String value;

  const ShowcaseMode(this.value);

  static ShowcaseMode? fromValue(String? value) {
    for (final mode in ShowcaseMode.values) {
      if (mode.value == value) return mode;
    }
    return null;
  }
}

class ShowcaseAccordionItemModel {
  final String heading;
  final String description;

  const ShowcaseAccordionItemModel({
    required this.heading,
    required this.description,
  });

  factory ShowcaseAccordionItemModel.fromJson(Map<String, dynamic> json) {
    return ShowcaseAccordionItemModel(
      heading: json['heading']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }
}

class ShowcaseAccordionModel {
  final String title;
  final List<ShowcaseAccordionItemModel> items;

  const ShowcaseAccordionModel({required this.title, required this.items});

  factory ShowcaseAccordionModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .map(
              (e) => ShowcaseAccordionItemModel.fromJson(
                e as Map<String, dynamic>,
              ),
            )
            .toList()
        : <ShowcaseAccordionItemModel>[];
    return ShowcaseAccordionModel(
      title: json['title']?.toString() ?? '',
      items: items,
    );
  }
}

class ShowcaseAppLinkModel {
  final String url;
  final String label;

  const ShowcaseAppLinkModel({required this.url, required this.label});

  factory ShowcaseAppLinkModel.fromJson(Map<String, dynamic> json) {
    return ShowcaseAppLinkModel(
      url: json['url']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}
