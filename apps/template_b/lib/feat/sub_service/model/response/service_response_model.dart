import 'package:common_components/common_components.dart';
import 'package:network/network.dart';

class ServiceResponseModel implements BaseModel {
  String? id;
  String? slug;
  String? label;
  String? title;
  String? subtitle;
  String? description;
  String? serviceImage;
  String? icon;
  String? serviceType;
  String? serviceTemplateId;
  String? titleBackgroundColor;
  String? descriptionBackgroundColor;
  int? order;
  ActionResponseModel? action;

  ServiceResponseModel({
    this.id,
    this.slug,
    this.label,
    this.title,
    this.subtitle,
    this.description,
    this.serviceImage,
    this.icon,
    this.serviceType,
    this.serviceTemplateId,
    this.titleBackgroundColor,
    this.descriptionBackgroundColor,
    this.order,
    this.action,
  });

  @override
  ServiceResponseModel fromJson(Map<String, dynamic> json) {
    return ServiceResponseModel(
      id: json['id'],
      slug: json['slug'],
      label: json['label'],
      title: json['title'],
      subtitle: json['subtitle'],
      description: json['description'],
      serviceImage: json['image'],
      icon: json['icon'],
      serviceType: json['serviceType'],
      serviceTemplateId: json['serviceTemplateId'],
      titleBackgroundColor: json['titleBackgroundColor'],
      descriptionBackgroundColor: json['descriptionBackgroundColor'],
      order: json['order'],
      action: json['action'] != null
          ? ActionResponseModel().fromJson(json['action'])
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'slug': slug,
      'label': label,
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'image': serviceImage,
      'icon': icon,
      'serviceType': serviceType,
      'serviceTemplateId': serviceTemplateId,
      'titleBackgroundColor': titleBackgroundColor,
      'descriptionBackgroundColor': descriptionBackgroundColor,
      'order': order,
      'actionConfig': action?.toJson(), // Key matched to JSON
    };
  }
}

class ActionResponseModel implements BaseModel {
  String? type;
  String? target;
  ConfigResponseModel? config;
  // action.variant — e.g. "list" | "accordion", lives at action level not inside config
  String? variant;
  String? localityMode;
  String? tenantServiceId;
  // Both set programmatically from the parent ServiceResponseModel when a card is tapped
  String? serviceSlug;
  String? serviceImage;
  // Also set programmatically from the parent ServiceResponseModel on tap —
  // the service's own description, needed by showcase screens (actionConfig
  // has no such field per the backend contract).
  String? serviceDescription;
  // Set when navigating from a locality confirmation so feature routes receive it
  String? localityId;
  // Showcase's discriminator/payload. Verified against a live services
  // response: these sit flat on the action object itself (sibling to
  // "type"), NOT nested under "config" like other action types — the
  // written API guide documents "actionConfig.mode"/"actionConfig.appStore"
  // etc., but real backend responses send
  // {"type": "showcase", "mode": "app_links", "appStore": {...}, "playStore": {...}}
  // with no "config" key at all. No live "accordion" mode sample was seen;
  // accordions is parsed the same way (flat) on the assumption it follows
  // the same convention as appStore/playStore — confirm if/when seen live.
  String? mode;
  List<ShowcaseAccordionModel>? accordions;
  ShowcaseAppLinkModel? appStore;
  ShowcaseAppLinkModel? playStore;
  // The human-readable municipality name, set alongside localityId — carried
  // through to the linkhub header so the user can see which locality they're viewing.
  String? localityName;

  ActionResponseModel({
    this.type,
    this.target,
    this.config,
    this.variant,
    this.localityMode,
    this.tenantServiceId,
    this.serviceSlug,
    this.serviceImage,
    this.serviceDescription,
    this.localityId,
    this.mode,
    this.accordions,
    this.appStore,
    this.playStore,
    this.localityName,
  });
  // extract action confrim from locationality on confirm.
  factory ActionResponseModel.fromLocalityChild(
    LocalityChildService child, {
    required String localityId,
    String? localityName,
  }) {
    return ActionResponseModel(
      type: child.actionType,
      target: child.actionTarget,
      variant: child.actionVariant,
      tenantServiceId: child.id,
      serviceImage: child.image,
      localityId: localityId,
      localityName: localityName,
      config: child.actionConfig.isNotEmpty
          ? ConfigResponseModel().fromJson(child.actionConfig)
          : null,
    );
  }

  @override
  ActionResponseModel fromJson(Map<String, dynamic> json) {
    return ActionResponseModel(
      type: json['type'],
      target: json['target'],
      config: json['config'] != null
          ? ConfigResponseModel().fromJson(json['config'])
          : null,
      variant: json['variant'],
      localityMode: json['localityMode'],
      tenantServiceId: json['tenantServiceId'],
      mode: json['mode'],
      accordions: json['accordions'] != null
          ? (json['accordions'] as List)
                .map(
                  (e) => ShowcaseAccordionModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      appStore: json['appStore'] != null
          ? ShowcaseAppLinkModel.fromJson(
              json['appStore'] as Map<String, dynamic>,
            )
          : null,
      playStore: json['playStore'] != null
          ? ShowcaseAppLinkModel.fromJson(
              json['playStore'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'target': target,
      'config': config?.toJson(),
      'variant': variant,
      'localityMode': localityMode,
      'tenantServiceId': tenantServiceId,
    };
  }
}

class ConfigResponseModel implements BaseModel {
  String? category;
  FiltersResponseModel? filters;
  String? view;
  // For url_webview actions: the target page (navigated to directly), or,
  // when `embedHtml` is set, the origin `embedHtml` should be loaded against
  // (e.g. the embed provider's domain) so cookies/localStorage/geolocation
  // resolve correctly.
  String? url;
  // Raw HTML/script-embed snippet the CMS can provide in place of navigating
  // to `url` for url_webview actions — loaded via loadHtmlString, with `url`
  // (if set) used as its base origin.
  String? embedHtml;
  String? layout;
  bool? toolbar;
  bool? injectTenant;
  List<ServiceResponseModel>? children;
  bool? requiredShortCode;
  bool? requireLogin;
  bool? requireLocalityServices;
  String? localityMode;
  String? tenantServiceId;
  List<LinkhubLinkModel>? links;
  List<LinkhubGroupModel>? groups;
  // Bottom-nav "service_hub" item can swap its nav-bar icon for a themed
  // image instead of the usual iconUrl when this is true.
  bool? showBgImage;
  String? serviceHubLightBGImage;
  String? serviceHubDarkBGImage;

  ConfigResponseModel({
    this.category,
    this.filters,
    this.view,
    this.url,
    this.embedHtml,
    this.layout,
    this.toolbar,
    this.injectTenant,
    this.children,
    this.requiredShortCode,
    this.requireLogin,
    this.requireLocalityServices,
    this.localityMode,
    this.tenantServiceId,
    this.links,
    this.groups,
    this.showBgImage,
    this.serviceHubLightBGImage,
    this.serviceHubDarkBGImage,
  });

  @override
  ConfigResponseModel fromJson(Map<String, dynamic> json) {
    return ConfigResponseModel(
      category: json['category'],
      filters: json['filters'] != null
          ? FiltersResponseModel().fromJson(json['filters'])
          : null,
      view: json['view'],
      url: json['url'],
      embedHtml: json['embedHtml'],
      layout: json['layout'],
      toolbar: json['toolbar'],
      injectTenant: json['injectTenant'],
      children: json['children'] != null
          ? (json['children'] as List)
                .map((i) => ServiceResponseModel().fromJson(i))
                .toList()
          : null,
      requiredShortCode: json['requireShortCode'],
      requireLogin: json['requireLogin'],
      requireLocalityServices: json['requireLocalityServices'],
      localityMode: json['localityMode'],
      tenantServiceId: json['tenantServiceId'],
      showBgImage: json['showBgImage'],
      serviceHubLightBGImage: json['serviceHubLightBGImage'],
      serviceHubDarkBGImage: json['serviceHubDarkBGImage'],
      links: json['links'] != null
          ? (json['links'] as List)
                .map(
                  (e) => LinkhubLinkModel.fromJson(e as Map<String, dynamic>),
                )
                .toList()
          : null,
      groups: json['groups'] != null
          ? (json['groups'] as List)
                .map(
                  (e) => LinkhubGroupModel.fromJson(e as Map<String, dynamic>),
                )
                .toList()
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'filters': filters?.toJson(),
      'view': view,
      'url': url,
      'embedHtml': embedHtml,
      'layout': layout,
      'toolbar': toolbar,
      'injectTenant': injectTenant,
      'children': children?.map((v) => v.toJson()).toList(),
      'requiredShortCode': requiredShortCode,
      'requireLogin': requireLogin,
      'requireLocalityServices': requireLocalityServices,
      'localityMode': localityMode,
      'tenantServiceId': tenantServiceId,
      'showBgImage': showBgImage,
      'serviceHubLightBGImage': serviceHubLightBGImage,
      'serviceHubDarkBGImage': serviceHubDarkBGImage,
      'links': links
          ?.map(
            (e) => {
              'title': e.title,
              'url': e.url,
              'action': e.action,
              'image': e.image,
            },
          )
          .toList(),
      'groups': groups
          ?.map(
            (e) => {
              'title': e.title,
              'image': e.image,
              'links': e.links
                  .map(
                    (l) => {
                      'title': l.title,
                      'url': l.url,
                      'action': l.action,
                      'image': l.image,
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
    };
  }
}

class FiltersResponseModel implements BaseModel {
  List<String>? enabled;
  String? defaultFilter;
  int? nearbyRadiusMeters;

  FiltersResponseModel({
    this.enabled,
    this.defaultFilter,
    this.nearbyRadiusMeters,
  });

  @override
  FiltersResponseModel fromJson(Map<String, dynamic> json) {
    return FiltersResponseModel(
      enabled: json['enabled'] != null
          ? List<String>.from(json['enabled'])
          : null,
      defaultFilter: json['default'], // Map 'default' key from JSON
      nearbyRadiusMeters: json['nearbyRadiusMeters'],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'default': defaultFilter,
      'nearbyRadiusMeters': nearbyRadiusMeters,
    };
  }
}
