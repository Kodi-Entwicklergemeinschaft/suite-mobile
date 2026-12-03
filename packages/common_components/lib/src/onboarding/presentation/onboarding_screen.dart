import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../base/base_stateful_widget.dart';
import '../data/models/onboarding_button_model.dart';

abstract class CommonOnboardingScreen extends BaseStatefulWidget {
  const CommonOnboardingScreen({super.key});

  FutureOr<void> onButtonAction(
    BuildContext context,
    WidgetRef ref,
    CommonOnboardingButtonModel button,
  );
}
