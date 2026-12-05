enum ActionConstant {
  category('category'),
  feature('feature'),
  serviceHub('service_hub'),
  urlWebview('url_webview'),
  urlBrowser('url_browser'),
  linkHub('linkhub'),
  showcase('showcase');

  final String name;

  const ActionConstant(this.name);

  static ActionConstant? fromName(String? name) {
    return ActionConstant.values
        .where((element) => element.name == name)
        .firstOrNull;
  }
}
