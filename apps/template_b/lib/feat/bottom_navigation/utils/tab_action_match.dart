import 'package:template_b/core/constants/action_constant.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

/// Index of the bottom-nav tab that already shows the screen [action] would
/// open, or -1 when no tab does.
///
/// Only `feature` and `category` actions can resolve to a tab; every other
/// action type opens its own screen.
int indexOfTabShowingAction(
  List<BottomNavItemModel>? tabs,
  ActionResponseModel action,
) {
  if (tabs == null) return -1;
  return tabs.indexWhere((tab) => tabShowsAction(tab, action));
}

/// Whether [tab] renders the same screen that [action] would open.
///
/// `target` alone is not an identity: every category action has
/// `target: "category"`, and the screen is picked by the category slug. A
/// category tab therefore matches only an action for the same category.
/// Feature tabs are built from the registry without config, so a feature
/// tab and a feature action with the same target show the same screen.
bool tabShowsAction(BottomNavItemModel tab, ActionResponseModel action) {
  final tabAction = tab.action;
  final target = action.target;
  if (tabAction == null || target == null || target.isEmpty) return false;
  if (tabAction.target != target) return false;

  if (_isCategory(action) || _isCategory(tabAction)) {
    final category = action.config?.category;
    if (category == null || category.isEmpty) return false;
    // A category tab lists its own `slug`, not `config.category`
    // (see `_generateUIObject` in the bottom navigation controller).
    return tab.slug == category;
  }

  return ActionConstant.fromName(action.type) == ActionConstant.feature &&
      ActionConstant.fromName(tabAction.type) == ActionConstant.feature;
}

bool _isCategory(ActionResponseModel action) =>
    action.type == ActionConstant.category.name ||
    action.target == ActionConstant.category.name;
