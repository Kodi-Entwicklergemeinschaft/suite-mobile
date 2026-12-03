enum ActionConstant {
  category('category'),
  feature('feature'),
  serviceHub('service_hub'),
  linkHub('linkhub'),
  urlWebview('url_webview'),
  urlBrowser('url_browser');

  final String name;

  const ActionConstant(this.name);

  static ActionConstant? fromName(String? name) {
    for (final element in ActionConstant.values) {
      if (element.name == name) return element;
    }
    return null;
  }
}
