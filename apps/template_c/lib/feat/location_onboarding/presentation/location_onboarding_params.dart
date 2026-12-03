import 'package:flutter/cupertino.dart';

/// Params for the intro-journey location screen only. The regular
/// "select location" flow uses `LocationSelectionParams`.
class LocationOnboardingParams {
  bool isSkip;
  void Function(BuildContext context) onConfirm;
  LocationOnboardingParams({required this.isSkip, required this.onConfirm});
}
