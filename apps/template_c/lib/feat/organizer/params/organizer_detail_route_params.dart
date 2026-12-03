/// Query-string params `organizer_detail`'s GoRoute builder needs, parsed and
/// built in one place so call sites and deep links stay in sync.
class OrganizerDetailRouteParams {
  final String id;
  final String name;
  final String? category;
  final String? logoUrl;
  final bool initiallySubscribed;

  const OrganizerDetailRouteParams({
    required this.id,
    this.name = '',
    this.category,
    this.logoUrl,
    this.initiallySubscribed = false,
  });

  factory OrganizerDetailRouteParams.fromQuery(Map<String, String> query) {
    return OrganizerDetailRouteParams(
      id: query['id'] ?? '',
      name: query['name'] ?? '',
      category: query['category'],
      logoUrl: query['logoUrl'],
      initiallySubscribed: query['subscribed'] == 'true',
    );
  }

  Map<String, String> toQuery() => {
    'id': id,
    if (name.isNotEmpty) 'name': name,
    if (category?.isNotEmpty == true) 'category': category!,
    if (logoUrl?.isNotEmpty == true) 'logoUrl': logoUrl!,
    if (initiallySubscribed) 'subscribed': 'true',
  };
}
